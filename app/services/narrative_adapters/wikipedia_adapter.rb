# frozen_string_literal: true

require "net/http"

module NarrativeAdapters
  class WikipediaAdapter
    WIKIPEDIA_BASE = "https://en.wikipedia.org/api/rest_v1/page/summary"
    USER_AGENT     = "Peregrino/0.1 (github.com/saramic/peregrino)"
    OPEN_TIMEOUT   = 3
    READ_TIMEOUT   = 8

    SNIPPET_WORD_LIMIT = 50

    def self.call(lat:, lng:, place:, address: {}, topic: nil, previous_narrative: nil, interests: nil, snippet: false)
      new(lat:, lng:, place:, address:, snippet:).call
    end

    def initialize(lat:, lng:, place:, address: {}, snippet: false)
      @lat     = lat
      @lng     = lng
      @place   = place
      @address = address || {}
      @snippet = snippet
    end

    def call
      summary = wikipedia_summary(@place)
      summary = truncate_to_snippet(summary) if @snippet
      { place: @place, summary:, next_topics: [] }
    end

    private

    # Wikipedia's extract is already-written text, not something we can ask
    # to be shorter — so a snippet just takes the leading ~50 words instead.
    def truncate_to_snippet(text)
      return text if text.blank?

      words = text.split
      return text if words.size <= SNIPPET_WORD_LIMIT

      "#{words.first(SNIPPET_WORD_LIMIT).join(' ')}…"
    end

    def wikipedia_summary(place)
      place_candidates(place).each do |candidate|
        encoded = URI.encode_www_form_component(candidate)
        data    = fetch_json(URI("#{WIKIPEDIA_BASE}/#{encoded}"))
        extract = first_paragraph(data&.fetch("extract", nil))
        return extract if extract.present?
      end
      nil
    end

    def first_paragraph(text)
      return nil if text.blank?
      text.split("\n").first&.strip.presence
    end

    def place_candidates(place)
      [
        place,
        @address["suburb"],
        @address["municipality"],
        @address["county"],
        @address["state_district"],
        @address["state"]
      ].compact.uniq
    end

    def fetch_json(uri)
      req = Net::HTTP::Get.new(uri)
      req["User-Agent"] = USER_AGENT
      req["Accept"]     = "application/json"
      res = Net::HTTP.start(uri.host, uri.port,
        use_ssl: uri.scheme == "https",
        open_timeout: OPEN_TIMEOUT,
        read_timeout: READ_TIMEOUT
      ) { |h| h.request(req) }
      return nil unless res.is_a?(Net::HTTPSuccess)
      JSON.parse(res.body)
    rescue
      nil
    end
  end
end
