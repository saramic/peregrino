require "rails_helper"

RSpec.describe RadiocommsSite, type: :model do
  describe ".near" do
    it "includes sites within the bounding box and excludes distant ones" do
      close = RadiocommsSite.create!(acma_site_id: 1, name: "Close Site", latitude: -33.87, longitude: 151.21)
      RadiocommsSite.create!(acma_site_id: 2, name: "Far Site", latitude: -37.81, longitude: 144.96)

      results = RadiocommsSite.near(lat: -33.87, lng: 151.21, radius_m: 1_000)

      expect(results).to contain_exactly(close)
    end
  end
end
