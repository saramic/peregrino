# frozen_string_literal: true

require "rails_helper"

RSpec.describe NarrativeAdapters::WikipediaAdapter do
  def adapter_with(extract, snippet: false)
    adapter = described_class.new(lat: -33.87, lng: 151.21, place: "Sydney", snippet:)
    allow(adapter).to receive(:fetch_json).and_return({ "extract" => extract })
    adapter
  end

  it "returns the full first paragraph by default" do
    long_paragraph = (%w[word] * 80).join(" ")
    result = adapter_with(long_paragraph).call

    expect(result[:summary]).to eq(long_paragraph)
  end

  it "truncates to about 50 words when snippet mode is on" do
    long_paragraph = (%w[word] * 80).join(" ")
    result = adapter_with(long_paragraph, snippet: true).call

    expect(result[:summary].split.size).to eq(50)
    expect(result[:summary]).to end_with("…")
  end

  it "leaves an already-short extract untouched in snippet mode" do
    short_paragraph = "A small coastal town."
    result = adapter_with(short_paragraph, snippet: true).call

    expect(result[:summary]).to eq(short_paragraph)
  end

  it "returns a nil summary when nothing is found, snippet mode or not" do
    result = adapter_with(nil, snippet: true).call

    expect(result[:summary]).to be_nil
  end
end
