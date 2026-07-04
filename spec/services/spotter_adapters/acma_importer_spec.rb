require "rails_helper"

RSpec.describe SpotterAdapters::AcmaImporter do
  subject(:importer) { described_class.new }

  describe "#site_record" do
    it "maps a CSV row to site attributes" do
      row = { "SITE_ID" => "1000", "LATITUDE" => "-12.471947", "LONGITUDE" => "130.845073",
              "NAME" => "Fort Hill Wharf DARWIN", "STATE" => "NT", "POSTCODE" => "0800" }

      expect(importer.send(:site_record, row)).to eq(
        acma_site_id: 1000, name: "Fort Hill Wharf DARWIN", state: "NT",
        postcode: "0800", latitude: -12.471947, longitude: 130.845073
      )
    end

    it "skips rows without usable coordinates" do
      row = { "SITE_ID" => "1000", "LATITUDE" => "", "LONGITUDE" => "", "NAME" => "No Coords" }

      expect(importer.send(:site_record, row)).to be_nil
    end
  end

  describe "#antenna_record" do
    it "maps a CSV row to antenna attributes, blanking absent fields" do
      row = { "ANTENNA_ID" => "10", "GAIN" => "8.7", "ANTENNA_SIZE" => "2", "ANTENNA_TYPE" => "Yagi",
              "MODEL" => "517(V)", "MANUFACTURER" => "AEA", "BAND_MIN_FREQ" => "", "BAND_MIN_FREQ_UNIT" => "MHz",
              "BAND_MAX_FREQ" => "", "BAND_MAX_FREQ_UNIT" => "MHz" }

      expect(importer.send(:antenna_record, row)).to eq(
        acma_antenna_id: 10, antenna_type: "Yagi", model: "517(V)", manufacturer: "AEA",
        gain: 8.7, antenna_size: 2.0, band_min_freq: nil, band_min_freq_unit: "MHz",
        band_max_freq: nil, band_max_freq_unit: "MHz"
      )
    end
  end

  describe "#client_record" do
    it "maps a CSV row to client attributes" do
      row = { "CLIENT_NO" => "102", "LICENCEE" => "Bruce Abrahams", "TRADING_NAME" => "" }

      expect(importer.send(:client_record, row)).to eq(
        acma_client_no: 102, licencee: "Bruce Abrahams", trading_name: nil
      )
    end
  end

  describe "#licence_record" do
    it "maps a CSV row to licence attributes" do
      row = { "LICENCE_NO" => "100000/1", "CLIENT_NO" => "46975", "SV_ID" => "3",
              "LICENCE_TYPE_NAME" => "Land Mobile", "LICENCE_CATEGORY_NAME" => "Land Mobile System 0-30MHz",
              "STATUS_TEXT" => "Granted", "DATE_ISSUED" => "2025-09-16", "DATE_OF_EXPIRY" => "2026-09-19",
              "SHIP_NAME" => "" }

      expect(importer.send(:licence_record, row)).to eq(
        licence_no: "100000/1", acma_client_no: 46975, sv_id: 3,
        licence_type_name: "Land Mobile", licence_category_name: "Land Mobile System 0-30MHz",
        status_text: "Granted", date_issued: "2025-09-16", date_of_expiry: "2026-09-19", ship_name: nil
      )
    end

    it "skips rows without a licence number" do
      expect(importer.send(:licence_record, { "LICENCE_NO" => "" })).to be_nil
    end
  end

  describe "#device_record" do
    it "maps a CSV row to device attributes" do
      row = { "SDD_ID" => "2856118116", "LICENCE_NO" => "9469862", "FREQUENCY" => "778000000",
              "BANDWIDTH" => "20000000", "TRANSMITTER_POWER" => "126", "TRANSMITTER_POWER_UNIT" => "W",
              "SITE_ID" => "101933", "ANTENNA_ID" => "81209", "POLARISATION" => "S", "AZIMUTH" => "270",
              "HEIGHT" => "18", "EIRP" => "1521", "EIRP_UNIT" => "W", "SV_ID" => "85", "CALL_SIGN" => "",
              "STATION_NAME" => "", "DEVICE_TYPE" => "T" }

      expect(importer.send(:device_record, row)).to eq(
        acma_sdd_id: 2_856_118_116, licence_no: "9469862", acma_site_id: 101_933, acma_antenna_id: 81_209,
        sv_id: 85, frequency: 778_000_000.0, bandwidth: 20_000_000.0, transmitter_power: 126.0,
        transmitter_power_unit: "W", eirp: 1521.0, eirp_unit: "W", height: 18.0, azimuth: 270.0,
        polarisation: "S", call_sign: nil, station_name: nil, device_type: "T"
      )
    end
  end
end
