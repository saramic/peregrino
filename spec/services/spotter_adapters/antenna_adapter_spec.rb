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
  end
end
