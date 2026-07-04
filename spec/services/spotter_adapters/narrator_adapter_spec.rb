require "rails_helper"

RSpec.describe SpotterAdapters::NarratorAdapter do
  describe "#build_prompt" do
    it "includes registered device details for an antenna candidate" do
      candidate = {
        kind: "antenna", name: "Castlereagh King MC", state: "NSW", distance_m: 120.4,
        devices: [
          { service: "Broadcasting", frequency_mhz: 100.0, power: "50.0W",
            height_m: 30.0, antenna_type: "Yagi", licensee: "Example Broadcasting Co" }
        ]
      }
      adapter = described_class.new(candidate:)

      prompt = adapter.send(:build_prompt)

      expect(prompt).to include("Registered transmitters at this site")
      expect(prompt).to include("Broadcasting, 100.0 MHz, 50.0W, 30.0m antenna height, Yagi, licensed to Example Broadcasting Co")
    end

    it "falls back to a generic prompt when no devices are known" do
      candidate = { kind: "antenna", name: "Mystery Mast", state: "NSW", distance_m: 500.0, devices: [] }
      adapter = described_class.new(candidate:)

      prompt = adapter.send(:build_prompt)

      expect(prompt).not_to include("Registered transmitters at this site")
      expect(prompt).to include("exact equipment and purpose aren't known in detail")
    end

    it "raises for an unknown kind" do
      adapter = described_class.new(candidate: { kind: "submarine" })

      expect { adapter.send(:build_prompt) }.to raise_error(ArgumentError, /unknown spotter kind/)
    end
  end
end
