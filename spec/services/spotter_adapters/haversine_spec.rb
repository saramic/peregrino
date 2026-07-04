require "rails_helper"

RSpec.describe SpotterAdapters::Haversine do
  describe ".distance_m" do
    it "returns zero for identical points" do
      expect(described_class.distance_m(-33.87, 151.21, -33.87, 151.21)).to eq(0)
    end

    it "approximates the known distance between Sydney and Melbourne" do
      distance = described_class.distance_m(-33.8688, 151.2093, -37.8136, 144.9631)
      expect(distance).to be_within(5_000).of(713_000)
    end
  end
end
