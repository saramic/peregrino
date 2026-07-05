# frozen_string_literal: true

class NarrativeService
  ADAPTERS = {
    "openai"    => NarrativeAdapters::OpenAiAdapter,
    "wikipedia" => NarrativeAdapters::WikipediaAdapter
  }.freeze

  def self.call(lat:, lng:, place: nil, address: nil, topic: nil, previous_narrative: nil, interests: nil, snippet: false, adapter: nil)
    new(lat:, lng:, place:, address:, topic:, previous_narrative:, interests:, snippet:, adapter:).call
  end

  # Auto-selects OpenAI when OPENAI_API_KEY is present unless NARRATIVE_ADAPTER overrides.
  def self.default_adapter
    name = ENV.fetch("NARRATIVE_ADAPTER") do
      ENV["OPENAI_API_KEY"].present? ? "openai" : "wikipedia"
    end
    ADAPTERS.fetch(name, ADAPTERS["wikipedia"])
  end

  def initialize(lat:, lng:, place: nil, address: nil, topic: nil, previous_narrative: nil, interests: nil, snippet: false, adapter: nil)
    @lat                = lat
    @lng                = lng
    @place              = place
    @address            = address
    @topic              = topic
    @previous_narrative = previous_narrative
    @interests          = interests
    @snippet            = snippet
    @adapter            = adapter
  end

  def call
    locality = LocalityService.call(lat: @lat, lng: @lng)
    return nil unless locality
    # Use place passed from the UI if present (already shown to the user),
    # but always fetch a fresh address — the JS never sends it and adapters need it.
    @place   ||= locality[:place]
    @address   = locality[:address]

    adapter = @adapter || self.class.default_adapter
    adapter.call(lat: @lat, lng: @lng, place: @place, address: @address, topic: @topic, previous_narrative: @previous_narrative, interests: @interests, snippet: @snippet)
  end
end
