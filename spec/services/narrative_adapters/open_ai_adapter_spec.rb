# frozen_string_literal: true

require "rails_helper"

RSpec.describe NarrativeAdapters::OpenAiAdapter do
  describe "#build_prompt" do
    it "biases the prompt toward a single selected interest" do
      adapter = described_class.new(lat: -33.87, lng: 151.21, place: "Sydney", interests: "N")
      prompt = adapter.send(:build_prompt, [], [], [])
      expect(prompt).to include("geology, the natural landscape")
    end

    it "combines two selected interests" do
      adapter = described_class.new(lat: -33.87, lng: 151.21, place: "Sydney", interests: "SA")
      prompt = adapter.send(:build_prompt, [], [], [])
      expect(prompt).to include("community and cultural history")
      expect(prompt).to include("art, architecture, design")
      expect(prompt).not_to include("geology, the natural landscape")
    end

    it "combines three selected interests" do
      adapter = described_class.new(lat: -33.87, lng: 151.21, place: "Sydney", interests: "NIE")
      prompt = adapter.send(:build_prompt, [], [], [])
      expect(prompt).to include("geology, the natural landscape")
      expect(prompt).to include("science, natural phenomena")
      expect(prompt).to include("industry, trade, exploration")
    end

    it "honors only the first three interests when more are passed" do
      adapter = described_class.new(lat: -33.87, lng: 151.21, place: "Sydney", interests: "NIEA")
      prompt = adapter.send(:build_prompt, [], [], [])
      expect(prompt).to include("geology, the natural landscape")
      expect(prompt).to include("science, natural phenomena")
      expect(prompt).to include("industry, trade, exploration")
      expect(prompt).not_to include("art, architecture, design")
    end

    it "omits any interest instruction when no interests are given" do
      adapter = described_class.new(lat: -33.87, lng: 151.21, place: "Sydney")
      prompt = adapter.send(:build_prompt, [], [], [])
      expect(prompt).not_to include("especially interested")
    end

    it "degrades gracefully for unrecognised interest letters" do
      adapter = described_class.new(lat: -33.87, lng: 151.21, place: "Sydney", interests: "XZ")
      prompt = adapter.send(:build_prompt, [], [], [])
      expect(prompt).not_to include("especially interested")
    end

    it "asks for the usual narration length by default" do
      adapter = described_class.new(lat: -33.87, lng: 151.21, place: "Sydney")
      prompt = adapter.send(:build_prompt, [], [], [])
      expect(prompt).to include("between 120 and 220 spoken words")
    end

    it "asks for a tight ~50-word snippet when snippet mode is on" do
      adapter = described_class.new(lat: -33.87, lng: 151.21, place: "Sydney", snippet: true)
      prompt = adapter.send(:build_prompt, [], [], [])
      expect(prompt).to include("around 50 spoken words")
      expect(prompt).not_to include("between 120 and 220 spoken words")
    end
  end
end
