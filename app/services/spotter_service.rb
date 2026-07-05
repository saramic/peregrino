# frozen_string_literal: true

class SpotterService
  ADAPTERS = {
    "ship"    => SpotterAdapters::ShipAdapter,
    "plane"   => SpotterAdapters::PlaneAdapter,
    "antenna" => SpotterAdapters::AntennaAdapter
  }.freeze

  def self.call(lat:, lng:, kind:)
    new(lat:, lng:, kind:).call
  end

  def initialize(lat:, lng:, kind:)
    @lat  = lat
    @lng  = lng
    @kind = kind
  end

  def call
    adapter = ADAPTERS[@kind]
    return nil unless adapter

    adapter.call(lat: @lat, lng: @lng)
  end
end
