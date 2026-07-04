require "rails_helper"

RSpec.describe SpotterService do
  describe ".call" do
    it "narrates whichever adapter found the closest candidate" do
      allow(SpotterAdapters::ShipAdapter).to receive(:call).and_return(kind: "ship", distance_m: 500)
      allow(SpotterAdapters::PlaneAdapter).to receive(:call).and_return(kind: "plane", distance_m: 50)
      allow(SpotterAdapters::AntennaAdapter).to receive(:call).and_return(kind: "antenna", distance_m: 1_000)
      allow(SpotterAdapters::NarratorAdapter).to receive(:call).and_return("It's a plane.")

      result = described_class.call(lat: -33.87, lng: 151.21)

      expect(SpotterAdapters::NarratorAdapter).to have_received(:call).with(candidate: { kind: "plane", distance_m: 50 })
      expect(result).to eq(kind: "plane", distance_m: 50, summary: "It's a plane.")
    end

    it "returns nil when every adapter comes back empty" do
      allow(SpotterAdapters::ShipAdapter).to receive(:call).and_return(nil)
      allow(SpotterAdapters::PlaneAdapter).to receive(:call).and_return(nil)
      allow(SpotterAdapters::AntennaAdapter).to receive(:call).and_return(nil)

      expect(described_class.call(lat: -33.87, lng: 151.21)).to be_nil
    end

    it "returns nil when narration fails even though a candidate was found" do
      allow(SpotterAdapters::ShipAdapter).to receive(:call).and_return(nil)
      allow(SpotterAdapters::PlaneAdapter).to receive(:call).and_return(nil)
      allow(SpotterAdapters::AntennaAdapter).to receive(:call).and_return(kind: "antenna", distance_m: 200)
      allow(SpotterAdapters::NarratorAdapter).to receive(:call).and_return(nil)

      expect(described_class.call(lat: -33.87, lng: 151.21)).to be_nil
    end
  end
end
