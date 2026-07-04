# frozen_string_literal: true

require "net/http"
require "zip"
require "csv"

module SpotterAdapters
  # Syncs the ACMA Register of Radiocommunications Licences extract —
  # published daily as a big multi-table zip — into local lookup tables:
  # sites (name + coordinates), antennas (kind/gain/frequency band),
  # licences (type/category/dates), clients (licensee), and devices (the
  # actual transmitters — the join of all of the above, carrying the
  # frequency/power/height/call sign for a specific installation).
  class AcmaImporter
    SOURCE_URL    = URI("https://web.acma.gov.au/rrl-updates/spectra_rrl.zip")
    USER_AGENT    = "Peregrino/0.1 (github.com/saramic/peregrino)"
    OPEN_TIMEOUT  = 10
    READ_TIMEOUT  = 120
    BATCH_SIZE    = 5_000
    MAX_REDIRECTS = 3

    def self.call
      new.call
    end

    def call
      zip_data = download(SOURCE_URL)
      return false unless zip_data

      Zip::File.open_buffer(zip_data) do |zip|
        import_clients(zip)
        import_licences(zip)
        import_antennas(zip)
        import_sites(zip)
        import_devices(zip)
      end
      true
    rescue => e
      Rails.logger.error { "[AcmaImporter] #{e.class}: #{e.message}" }
      false
    end

    private

    def import_sites(zip)
      stream_upsert(zip, "site.csv", RadiocommsSite, unique_by: :acma_site_id) { |row| site_record(row) }
    end

    def import_antennas(zip)
      stream_upsert(zip, "antenna.csv", RadiocommsAntenna, unique_by: :acma_antenna_id) { |row| antenna_record(row) }
    end

    def import_clients(zip)
      stream_upsert(zip, "client.csv", RadiocommsClient, unique_by: :acma_client_no) { |row| client_record(row) }
    end

    def import_licences(zip)
      stream_upsert(zip, "licence.csv", RadiocommsLicence, unique_by: :licence_no) { |row| licence_record(row) }
    end

    def import_devices(zip)
      stream_upsert(zip, "device_details.csv", RadiocommsDevice, unique_by: :acma_sdd_id) { |row| device_record(row) }
    end

    def site_record(row)
      lat = row["LATITUDE"].presence&.to_f
      lng = row["LONGITUDE"].presence&.to_f
      return nil unless lat && lng

      {
        acma_site_id: row["SITE_ID"].to_i,
        name:         row["NAME"],
        state:        row["STATE"],
        postcode:     row["POSTCODE"],
        latitude:     lat,
        longitude:    lng
      }
    end

    def antenna_record(row)
      {
        acma_antenna_id:    row["ANTENNA_ID"].to_i,
        antenna_type:       row["ANTENNA_TYPE"].presence,
        model:              row["MODEL"].presence,
        manufacturer:       row["MANUFACTURER"].presence,
        gain:               row["GAIN"].presence&.to_f,
        antenna_size:       row["ANTENNA_SIZE"].presence&.to_f,
        band_min_freq:      row["BAND_MIN_FREQ"].presence&.to_f,
        band_min_freq_unit: row["BAND_MIN_FREQ_UNIT"].presence,
        band_max_freq:      row["BAND_MAX_FREQ"].presence&.to_f,
        band_max_freq_unit: row["BAND_MAX_FREQ_UNIT"].presence
      }
    end

    def client_record(row)
      {
        acma_client_no: row["CLIENT_NO"].to_i,
        licencee:       row["LICENCEE"].presence,
        trading_name:   row["TRADING_NAME"].presence
      }
    end

    def licence_record(row)
      return nil if row["LICENCE_NO"].blank?

      {
        licence_no:            row["LICENCE_NO"],
        acma_client_no:        row["CLIENT_NO"].presence&.to_i,
        sv_id:                 row["SV_ID"].presence&.to_i,
        licence_type_name:     row["LICENCE_TYPE_NAME"].presence,
        licence_category_name: row["LICENCE_CATEGORY_NAME"].presence,
        status_text:           row["STATUS_TEXT"].presence,
        date_issued:           row["DATE_ISSUED"].presence,
        date_of_expiry:        row["DATE_OF_EXPIRY"].presence,
        ship_name:             row["SHIP_NAME"].presence
      }
    end

    def device_record(row)
      {
        acma_sdd_id:            row["SDD_ID"].to_i,
        licence_no:             row["LICENCE_NO"].presence,
        acma_site_id:           row["SITE_ID"].presence&.to_i,
        acma_antenna_id:        row["ANTENNA_ID"].presence&.to_i,
        sv_id:                  row["SV_ID"].presence&.to_i,
        frequency:              row["FREQUENCY"].presence&.to_f,
        bandwidth:              row["BANDWIDTH"].presence&.to_f,
        transmitter_power:      row["TRANSMITTER_POWER"].presence&.to_f,
        transmitter_power_unit: row["TRANSMITTER_POWER_UNIT"].presence,
        eirp:                   row["EIRP"].presence&.to_f,
        eirp_unit:              row["EIRP_UNIT"].presence,
        height:                 row["HEIGHT"].presence&.to_f,
        azimuth:                row["AZIMUTH"].presence&.to_f,
        polarisation:           row["POLARISATION"].presence,
        call_sign:              row["CALL_SIGN"].presence,
        station_name:           row["STATION_NAME"].presence,
        device_type:            row["DEVICE_TYPE"].presence
      }
    end

    # Streams a CSV entry out of the zip and upserts it in bounded-size
    # batches — device_details.csv alone is ~2.1M rows, too many to hold in
    # memory as a single array before upserting.
    def stream_upsert(zip, filename, model, unique_by:)
      entry = zip.glob(filename).first
      unless entry
        Rails.logger.error { "[AcmaImporter] #{filename} missing from extract" }
        return 0
      end

      count = 0
      batch = []
      entry.get_input_stream do |io|
        CSV.new(io, headers: true).each do |row|
          record = yield(row)
          next unless record

          batch << record
          next unless batch.size >= BATCH_SIZE

          model.upsert_all(batch, unique_by:)
          count += batch.size
          batch.clear
        end
      end
      unless batch.empty?
        model.upsert_all(batch, unique_by:)
        count += batch.size
      end

      Rails.logger.info { "[AcmaImporter] upserted #{count} #{model.table_name}" }
      count
    end

    def download(uri, redirects_left: MAX_REDIRECTS)
      res = Net::HTTP.start(uri.host, uri.port,
        use_ssl: true,
        open_timeout: OPEN_TIMEOUT,
        read_timeout: READ_TIMEOUT
      ) do |http|
        req = Net::HTTP::Get.new(uri)
        req["User-Agent"] = USER_AGENT
        http.request(req)
      end

      case res
      when Net::HTTPSuccess
        res.body
      when Net::HTTPRedirection
        return nil if redirects_left <= 0
        download(URI(res["location"]), redirects_left: redirects_left - 1)
      else
        Rails.logger.error { "[AcmaImporter] HTTP #{res.code} fetching #{uri}" }
        nil
      end
    end
  end
end
