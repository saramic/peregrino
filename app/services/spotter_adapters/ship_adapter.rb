# frozen_string_literal: true

require "websocket-client-simple"

module SpotterAdapters
  # Finds the nearest vessel via aisstream.io's free AIS WebSocket feed
  # (https://aisstream.io/documentation). AIS is a live stream rather than a
  # request/response API, so each call opens a short-lived connection,
  # collects position reports for a few seconds, then closes it.
  class ShipAdapter
    STREAM_URL           = "wss://stream.aisstream.io/v0/stream"
    RADIUS_M             = 3_000
    LISTEN_SECONDS       = 8
    MAX_CANDIDATES       = 5
    METRES_PER_DEGREE_LAT = 111_320.0

    def self.call(lat:, lng:)
      new(lat:, lng:).call
    end

    def initialize(lat:, lng:)
      @lat        = lat
      @lng        = lng
      @candidates = {}
      @mutex      = Mutex.new
    end

    def call
      return nil unless ENV["AISSTREAM_API_KEY"].present?

      listen
      @candidates.values
        .select { |c| c[:distance_m] <= RADIUS_M }
        .sort_by { |c| c[:distance_m] }
        .first(MAX_CANDIDATES)
    rescue => e
      Rails.logger.error { "[ShipAdapter] #{e.class}: #{e.message}" }
      nil
    end

    private

    def listen
      ws = WebSocket::Client::Simple.connect(STREAM_URL)
      # event_emitter's #emit dispatches callbacks via instance_exec, which
      # rebinds `self` to the Client instance — so bare calls to our own
      # private methods must go through an explicitly captured reference.
      adapter = self

      ws.on(:open) { ws.send(adapter.__send__(:subscribe_message)) }
      ws.on(:message) { |msg| adapter.__send__(:handle_message, msg.data) }
      ws.on(:error) { |e| Rails.logger.error { "[ShipAdapter] websocket error: #{e.message}" } }

      sleep LISTEN_SECONDS
    ensure
      ws&.close
    end

    def subscribe_message
      pad = RADIUS_M / METRES_PER_DEGREE_LAT * 1.5
      JSON.generate(
        APIKey: ENV.fetch("AISSTREAM_API_KEY"),
        BoundingBoxes: [ [ [ @lat - pad, @lng - pad ], [ @lat + pad, @lng + pad ] ] ],
        FilterMessageTypes: [ "PositionReport" ]
      )
    end

    def handle_message(raw)
      data   = JSON.parse(raw)
      report = data.dig("Message", "PositionReport")
      return unless report

      lat = report["Latitude"]
      lng = report["Longitude"]
      mmsi = data.dig("MetaData", "MMSI") || report["UserID"]
      return unless lat && lng && mmsi

      @mutex.synchronize do
        @candidates[mmsi] = {
          kind:       "ship",
          mmsi:       mmsi,
          name:       data.dig("MetaData", "ShipName")&.strip.presence,
          lat:        lat,
          lng:        lng,
          distance_m: Haversine.distance_m(@lat, @lng, lat, lng)
        }
      end
    rescue JSON::ParserError
      nil
    end
  end
end
