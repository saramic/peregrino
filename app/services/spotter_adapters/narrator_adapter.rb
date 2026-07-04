# frozen_string_literal: true

require "net/http"

module SpotterAdapters
  # Asks the LLM to describe a single already-identified entity (ship, plane
  # or antenna) — a focused counterpart to NarrativeAdapters::OpenAiAdapter's
  # area narration.
  class NarratorAdapter
    OPENAI_URL   = URI("https://api.openai.com/v1/chat/completions")
    USER_AGENT   = "Peregrino/0.1 (github.com/saramic/peregrino)"
    MODEL        = "gpt-4o-mini"
    OPEN_TIMEOUT = 5
    READ_TIMEOUT = 20

    def self.call(candidate:)
      new(candidate:).call
    end

    def initialize(candidate:)
      @candidate = candidate
    end

    def call
      openai_summary(build_prompt)
    end

    private

    def build_prompt
      case @candidate[:kind]
      when "ship"    then ship_prompt
      when "plane"   then plane_prompt
      when "antenna" then antenna_prompt
      else raise ArgumentError, "unknown spotter kind: #{@candidate[:kind]}"
      end
    end

    def ship_prompt
      c = @candidate
      <<~PROMPT
        A traveller has just spotted a ship nearby and wants to know what it is.

        AIS data:
        - MMSI: #{c[:mmsi]}
        #{"- Name: #{c[:name]}" if c[:name]}
        - Roughly #{c[:distance_m].round}m away

        In 2-3 warm, conversational sentences suitable for being read aloud,
        tell the traveller what's known about this vessel. If you recognise
        the name, share genuinely interesting context (likely vessel type,
        role, notable history) but never invent specifics you aren't
        confident about — a short, honest answer beats a fabricated one.
        Do not use markdown.

        Respond with JSON only: {"summary": "..."}
      PROMPT
    end

    def plane_prompt
      c = @candidate
      <<~PROMPT
        A traveller has just spotted an aircraft overhead and wants to know
        what it is.

        ADS-B data:
        - Callsign: #{c[:callsign] || "unknown"}
        - ICAO24 address: #{c[:icao24]}
        - Registered/operating country: #{c[:origin_country]}
        - Altitude: #{c[:altitude_m] ? "#{c[:altitude_m].round}m" : "unknown"}
        - Roughly #{c[:distance_m].round}m away (ground track)

        In 2-3 warm, conversational sentences suitable for being read aloud,
        tell the traveller what's likely known about this flight. If the
        callsign suggests a specific airline or route, mention it, but never
        invent specifics you aren't confident about. Do not use markdown.

        Respond with JSON only: {"summary": "..."}
      PROMPT
    end

    def antenna_prompt
      c = @candidate
      devices = c[:devices] || []
      <<~PROMPT
        A traveller has just noticed a radio antenna, mast or tower nearby
        and wants to know what it is.

        ACMA Register of Radiocommunications Licences data:
        - Site name: #{c[:name]}
        - State: #{c[:state]}
        - Roughly #{c[:distance_m].round}m away
        #{devices_block(devices)}
        In 2-3 warm, conversational sentences suitable for being read aloud,
        tell the traveller what this site is used for. #{devices.any? ? "Lean on the specific service, frequency, power, antenna kind and height above where they help the story." : "The exact equipment and purpose aren't known in detail here, so speak in general terms about what this kind of registered site is likely for."}
        Never invent specifics you aren't confident about. Do not use markdown.

        Respond with JSON only: {"summary": "..."}
      PROMPT
    end

    def devices_block(devices)
      return "" if devices.empty?

      "\nRegistered transmitters at this site (tallest first):\n" +
        devices.map { |d| "- #{device_line(d)}" }.join("\n") + "\n"
    end

    def device_line(device)
      [
        device[:service],
        (device[:frequency_mhz] && "#{device[:frequency_mhz]} MHz"),
        device[:power],
        (device[:height_m] && "#{device[:height_m]}m antenna height"),
        device[:antenna_type],
        (device[:licensee] && "licensed to #{device[:licensee]}")
      ].compact.join(", ")
    end

    def openai_summary(prompt)
      body = JSON.generate(
        model: MODEL,
        messages: [ { role: "user", content: prompt } ],
        response_format: { type: "json_object" },
        max_tokens: 200,
        temperature: 0.5
      )

      req = Net::HTTP::Post.new(OPENAI_URL)
      req["Authorization"] = "Bearer #{ENV.fetch('OPENAI_API_KEY')}"
      req["Content-Type"]  = "application/json"
      req["User-Agent"]    = USER_AGENT
      req.body = body

      res = Net::HTTP.start(OPENAI_URL.host, OPENAI_URL.port,
        use_ssl: true, open_timeout: OPEN_TIMEOUT, read_timeout: READ_TIMEOUT
      ) { |h| h.request(req) }
      return nil unless res.is_a?(Net::HTTPSuccess)

      content = JSON.parse(res.body).dig("choices", 0, "message", "content")
      return nil unless content
      JSON.parse(content)["summary"]
    rescue KeyError
      Rails.logger.error { "[SpotterAdapters::NarratorAdapter] OPENAI_API_KEY is not set" }
      nil
    rescue => e
      Rails.logger.error { "[SpotterAdapters::NarratorAdapter] #{e.class}: #{e.message}" }
      nil
    end
  end
end
