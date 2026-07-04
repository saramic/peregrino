# frozen_string_literal: true

class SpotterService
  ADAPTERS = {
    "ship"    => SpotterAdapters::ShipAdapter,
    "plane"   => SpotterAdapters::PlaneAdapter,
    "antenna" => SpotterAdapters::AntennaAdapter
  }.freeze

  def self.call(lat:, lng:)
    new(lat:, lng:).call
  end

  def initialize(lat:, lng:)
    @lat = lat
    @lng = lng
  end

  def call
    candidate = best_candidate
    return nil unless candidate

    summary = SpotterAdapters::NarratorAdapter.call(candidate:)
    return nil unless summary

    candidate.merge(summary:)
  end

  private

  # Queries every "what's that?" source in parallel — each adapter is
  # optional (missing credentials or nothing nearby just yields nil) — and
  # narrates whichever real candidate turned out closest.
  def best_candidate
    threads = ADAPTERS.transform_values { |adapter| Thread.new { adapter.call(lat: @lat, lng: @lng) } }
    threads.transform_values(&:value).values.compact.min_by { |c| c[:distance_m] }
  end
end
