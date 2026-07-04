require "rails_helper"

RSpec.describe SpotterService do
  describe ".call" do
    it "narrates the candidate found by the requested kind's adapter" do
      allow(SpotterAdapters::PlaneAdapter).to receive(:call).and_return(kind: "plane", distance_m: 50)
      allow(SpotterAdapters::NarratorAdapter).to receive(:call).and_return("It's a plane.")

      result = described_class.call(lat: -33.87, lng: 151.21, kind: "plane")

      expect(SpotterAdapters::PlaneAdapter).to have_received(:call).with(lat: -33.87, lng: 151.21)
      expect(SpotterAdapters::NarratorAdapter).to have_received(:call).with(candidate: { kind: "plane", distance_m: 50 })
      expect(result).to eq(kind: "plane", distance_m: 50, summary: "It's a plane.")
    end

    it "does not query the other adapters" do
      allow(SpotterAdapters::PlaneAdapter).to receive(:call).and_return(kind: "plane", distance_m: 50)
      allow(SpotterAdapters::ShipAdapter).to receive(:call)
      allow(SpotterAdapters::AntennaAdapter).to receive(:call)
      allow(SpotterAdapters::NarratorAdapter).to receive(:call).and_return("It's a plane.")

      described_class.call(lat: -33.87, lng: 151.21, kind: "plane")

      expect(SpotterAdapters::ShipAdapter).not_to have_received(:call)
      expect(SpotterAdapters::AntennaAdapter).not_to have_received(:call)
    end

    it "returns nil when the requested kind's adapter finds nothing" do
      allow(SpotterAdapters::ShipAdapter).to receive(:call).and_return(nil)

      expect(described_class.call(lat: -33.87, lng: 151.21, kind: "ship")).to be_nil
    end

    it "returns nil when narration fails even though a candidate was found" do
      allow(SpotterAdapters::AntennaAdapter).to receive(:call).and_return(kind: "antenna", distance_m: 200)
      allow(SpotterAdapters::NarratorAdapter).to receive(:call).and_return(nil)

      expect(described_class.call(lat: -33.87, lng: 151.21, kind: "antenna")).to be_nil
    end

    it "returns nil for an unrecognised kind" do
      expect(described_class.call(lat: -33.87, lng: 151.21, kind: "submarine")).to be_nil
    end
  end
end
