require "rails_helper"

RSpec.describe SpotterService do
  describe ".call" do
    it "delegates to the requested kind's adapter and returns its candidates" do
      allow(SpotterAdapters::PlaneAdapter).to receive(:call).and_return([ { kind: "plane", distance_m: 50 } ])

      result = described_class.call(lat: -33.87, lng: 151.21, kind: "plane")

      expect(SpotterAdapters::PlaneAdapter).to have_received(:call).with(lat: -33.87, lng: 151.21)
      expect(result).to eq([ { kind: "plane", distance_m: 50 } ])
    end

    it "does not query the other adapters" do
      allow(SpotterAdapters::PlaneAdapter).to receive(:call).and_return([])
      allow(SpotterAdapters::ShipAdapter).to receive(:call)
      allow(SpotterAdapters::AntennaAdapter).to receive(:call)

      described_class.call(lat: -33.87, lng: 151.21, kind: "plane")

      expect(SpotterAdapters::ShipAdapter).not_to have_received(:call)
      expect(SpotterAdapters::AntennaAdapter).not_to have_received(:call)
    end

    it "returns nil when the requested kind's adapter is unavailable" do
      allow(SpotterAdapters::ShipAdapter).to receive(:call).and_return(nil)

      expect(described_class.call(lat: -33.87, lng: 151.21, kind: "ship")).to be_nil
    end

    it "returns an empty array when nothing is nearby" do
      allow(SpotterAdapters::AntennaAdapter).to receive(:call).and_return([])

      expect(described_class.call(lat: -33.87, lng: 151.21, kind: "antenna")).to eq([])
    end

    it "returns nil for an unrecognised kind" do
      expect(described_class.call(lat: -33.87, lng: 151.21, kind: "submarine")).to be_nil
    end
  end
end
