require "rails_helper"

RSpec.describe SpotterAdapters::AntennaAdapter do
  describe ".call" do
    it "returns the nearest site within range" do
      RadiocommsSite.create!(acma_site_id: 1, name: "Nearby Mast", latitude: -33.8710, longitude: 151.2110)
      RadiocommsSite.create!(acma_site_id: 2, name: "Distant Mast", latitude: -33.95, longitude: 151.30)

      result = described_class.call(lat: -33.8700, lng: 151.2100)

      expect(result).to include(kind: "antenna", name: "Nearby Mast")
    end

    it "returns nil when nothing is within range" do
      RadiocommsSite.create!(acma_site_id: 1, name: "Distant Mast", latitude: -33.95, longitude: 151.30)

      result = described_class.call(lat: -33.8700, lng: 151.2100)

      expect(result).to be_nil
    end

    it "returns nil when no sites exist" do
      expect(described_class.call(lat: -33.8700, lng: 151.2100)).to be_nil
    end

    it "includes the tallest registered devices, with antenna and licensee details" do
      site = RadiocommsSite.create!(acma_site_id: 1, name: "Nearby Mast", latitude: -33.8710, longitude: 151.2110)
      antenna = RadiocommsAntenna.create!(acma_antenna_id: 1, antenna_type: "Yagi")
      client = RadiocommsClient.create!(acma_client_no: 1, licencee: "Example Broadcasting Co")
      RadiocommsLicence.create!(licence_no: "L1", acma_client_no: 1, sv_id: 1)
      RadiocommsDevice.create!(
        acma_sdd_id: 1, acma_site_id: 1, acma_antenna_id: 1, licence_no: "L1", sv_id: 1,
        frequency: 100_000_000, transmitter_power: 50, transmitter_power_unit: "W", height: 30
      )
      RadiocommsDevice.create!(acma_sdd_id: 2, acma_site_id: 1, height: 10)

      result = described_class.call(lat: -33.8700, lng: 151.2100)

      expect(result[:devices].first).to eq(
        service: "Broadcasting",
        frequency_mhz: 100.0,
        power: "50.0W",
        height_m: 30.0,
        antenna_type: "Yagi",
        licensee: "Example Broadcasting Co"
      )
      expect(result[:devices].size).to eq(2)
      expect(result[:devices].last[:height_m]).to eq(10.0)
      expect(site.radiocomms_devices.count).to eq(2)
    end

    it "falls back to EIRP when raw transmitter power isn't recorded" do
      RadiocommsSite.create!(acma_site_id: 1, name: "Nearby Mast", latitude: -33.8710, longitude: 151.2110)
      RadiocommsDevice.create!(acma_sdd_id: 1, acma_site_id: 1, eirp: 1521, eirp_unit: "W")

      result = described_class.call(lat: -33.8700, lng: 151.2100)

      expect(result[:devices].first[:power]).to eq("1521.0W EIRP")
    end

    it "returns an empty devices list when the site has no registered devices" do
      RadiocommsSite.create!(acma_site_id: 1, name: "Nearby Mast", latitude: -33.8710, longitude: 151.2110)

      result = described_class.call(lat: -33.8700, lng: 151.2100)

      expect(result[:devices]).to eq([])
    end
  end
end
