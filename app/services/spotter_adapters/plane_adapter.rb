# frozen_string_literal: true

require "net/http"

module SpotterAdapters
  # Finds the nearest tracked aircraft via the OpenSky Network's free
  # ADS-B feed (https://opensky-network.org/apidocs).
  class PlaneAdapter
    AUTH_URL     = URI("https://auth.opensky-network.org/auth/realms/opensky-network/protocol/openid-connect/token")
    STATES_URL   = URI("https://opensky-network.org/api/states/all")
    USER_AGENT   = "Peregrino/0.1 (github.com/saramic/peregrino)"
    OPEN_TIMEOUT = 5
    READ_TIMEOUT = 10
    RADIUS_M     = 15_000
    MAX_CANDIDATES = 5
    METRES_PER_DEGREE_LAT = 111_320.0
    TOKEN_CACHE_KEY       = "opensky_access_token"

    def self.call(lat:, lng:)
      new(lat:, lng:).call
    end

    def initialize(lat:, lng:)
      @lat = lat
      @lng = lng
    end

    def call
      return nil unless ENV["OPENSKY_CLIENT_ID"].present? && ENV["OPENSKY_CLIENT_SECRET"].present?

      token = fetch_token
      return nil unless token

      states = fetch_states(token)
      return nil if states.blank?

      states.filter_map { |state| build_candidate(state) }
        .select { |c| c[:distance_m] <= RADIUS_M }
        .sort_by { |c| c[:distance_m] }
        .first(MAX_CANDIDATES)
    rescue => e
      Rails.logger.error { "[PlaneAdapter] #{e.class}: #{e.message}" }
      nil
    end

    private

    def fetch_token
      cached = Rails.cache.read(TOKEN_CACHE_KEY)
      return cached if cached

      body = URI.encode_www_form(
        grant_type:    "client_credentials",
        client_id:     ENV.fetch("OPENSKY_CLIENT_ID"),
        client_secret: ENV.fetch("OPENSKY_CLIENT_SECRET")
      )
      req = Net::HTTP::Post.new(AUTH_URL)
      req["Content-Type"] = "application/x-www-form-urlencoded"
      req["User-Agent"]   = USER_AGENT
      req.body = body

      res = Net::HTTP.start(AUTH_URL.host, AUTH_URL.port,
        use_ssl: true, open_timeout: OPEN_TIMEOUT, read_timeout: READ_TIMEOUT
      ) { |h| h.request(req) }
      return nil unless res.is_a?(Net::HTTPSuccess)

      data  = JSON.parse(res.body)
      token = data["access_token"]
      return nil unless token

      ttl = [ data["expires_in"].to_i - 60, 60 ].max
      Rails.cache.write(TOKEN_CACHE_KEY, token, expires_in: ttl.seconds)
      token
    end

    def fetch_states(token)
      delta  = RADIUS_M / METRES_PER_DEGREE_LAT
      params = URI.encode_www_form(
        lamin: @lat - delta, lamax: @lat + delta,
        lomin: @lng - delta, lomax: @lng + delta
      )
      uri = URI("#{STATES_URL}?#{params}")
      req = Net::HTTP::Get.new(uri)
      req["Authorization"] = "Bearer #{token}"
      req["User-Agent"]    = USER_AGENT

      res = Net::HTTP.start(uri.host, uri.port,
        use_ssl: true, open_timeout: OPEN_TIMEOUT, read_timeout: READ_TIMEOUT
      ) { |h| h.request(req) }
      return nil unless res.is_a?(Net::HTTPSuccess)
      JSON.parse(res.body)["states"]
    end

    # Indices per the OpenSky state vector spec: icao24, callsign,
    # origin_country, time_position, last_contact, longitude, latitude,
    # baro_altitude, on_ground, velocity, true_track, vertical_rate,
    # sensors, geo_altitude, squawk, spi, position_source.
    def build_candidate(state)
      lng = state[5]
      lat = state[6]
      return nil unless lat && lng

      {
        kind:           "plane",
        icao24:         state[0],
        callsign:       state[1]&.strip.presence,
        origin_country: state[2],
        altitude_m:     state[13] || state[7],
        on_ground:      state[8],
        lat:            lat,
        lng:            lng,
        distance_m:     Haversine.distance_m(@lat, @lng, lat, lng)
      }
    end
  end
end
