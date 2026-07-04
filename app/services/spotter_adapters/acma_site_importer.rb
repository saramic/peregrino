# frozen_string_literal: true

require "net/http"
require "zip"
require "csv"

module SpotterAdapters
  # Syncs the ACMA Register of Radiocommunications Licences "site" extract —
  # published daily as a big multi-table zip — into a local geo-lookup table.
  # We only import site.csv (name + coordinates); the licensee/frequency
  # detail lives in a much larger device_details.csv we don't pull in yet.
  class AcmaSiteImporter
    SOURCE_URL   = URI("https://web.acma.gov.au/rrl-updates/spectra_rrl.zip")
    USER_AGENT   = "Peregrino/0.1 (github.com/saramic/peregrino)"
    OPEN_TIMEOUT   = 10
    READ_TIMEOUT   = 120
    BATCH_SIZE     = 2_000
    MAX_REDIRECTS  = 3

    def self.call
      new.call
    end

    def call
      zip_data = download(SOURCE_URL)
      return false unless zip_data

      rows = read_site_rows(zip_data)
      if rows.empty?
        Rails.logger.error { "[AcmaSiteImporter] site.csv had no usable rows" }
        return false
      end

      rows.each_slice(BATCH_SIZE) do |batch|
        RadiocommsSite.upsert_all(batch, unique_by: :acma_site_id)
      end
      Rails.logger.info { "[AcmaSiteImporter] upserted #{rows.size} radiocomms sites" }
      true
    rescue => e
      Rails.logger.error { "[AcmaSiteImporter] #{e.class}: #{e.message}" }
      false
    end

    private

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
        Rails.logger.error { "[AcmaSiteImporter] HTTP #{res.code} fetching #{uri}" }
        nil
      end
    end

    def read_site_rows(zip_data)
      rows = []
      Zip::File.open_buffer(zip_data) do |zip|
        entry = zip.glob("site.csv").first
        return [] unless entry

        entry.get_input_stream do |io|
          CSV.new(io, headers: true).each do |row|
            lat = row["LATITUDE"].presence&.to_f
            lng = row["LONGITUDE"].presence&.to_f
            next unless lat && lng

            rows << {
              acma_site_id: row["SITE_ID"].to_i,
              name:         row["NAME"],
              state:        row["STATE"],
              postcode:     row["POSTCODE"],
              latitude:     lat,
              longitude:    lng
            }
          end
        end
      end
      rows
    end
  end
end
