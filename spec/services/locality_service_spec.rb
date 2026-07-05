# frozen_string_literal: true

require "rails_helper"

RSpec.describe LocalityService do
  def service_with(address)
    service = described_class.new(lat: -33.838, lng: 151.2568)
    allow(service).to receive(:fetch_json).and_return({ "address" => address })
    service
  end

  it "prefers a suburb over the enclosing city for a dense metro address" do
    result = service_with(
      "neighbourhood" => "Clifton Gardens",
      "suburb" => "Mosman",
      "borough" => "Lower North Shore",
      "city" => "Sydney",
      "state" => "New South Wales"
    ).call

    expect(result[:place]).to eq("Mosman")
  end

  it "falls back to a rural town when no suburb exists, ahead of a distant postal city" do
    result = service_with("town" => "Bunyip", "city" => "Melbourne", "state" => "Victoria").call

    expect(result[:place]).to eq("Bunyip")
  end

  it "falls back through the hierarchy to the state when nothing finer is available" do
    result = service_with("state" => "Victoria").call

    expect(result[:place]).to eq("Victoria")
  end

  it "returns nil when the address has no usable place name" do
    result = service_with({}).call

    expect(result).to be_nil
  end

  it "returns nil when the Nominatim lookup itself fails" do
    service = described_class.new(lat: 0, lng: 0)
    allow(service).to receive(:fetch_json).and_return(nil)

    expect(service.call).to be_nil
  end
end
