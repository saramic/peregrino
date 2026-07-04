# frozen_string_literal: true

module SpotterAdapters
  # Finds the nearest ACMA-licensed radiocommunications site (tower, mast,
  # rooftop installation) from the locally synced RadiocommsSite table.
  class AntennaAdapter
    RADIUS_M = 1_500

    def self.call(lat:, lng:)
      new(lat:, lng:).call
    end

    def initialize(lat:, lng:)
      @lat = lat
      @lng = lng
    end

    def call
      nearest = RadiocommsSite.near(lat: @lat, lng: @lng, radius_m: RADIUS_M)
        .filter_map { |site| build_candidate(site) }
        .min_by { |candidate| candidate[:distance_m] }

      return nil unless nearest && nearest[:distance_m] <= RADIUS_M
      nearest
    rescue => e
      Rails.logger.error { "[AntennaAdapter] #{e.class}: #{e.message}" }
      nil
    end

    private

    def build_candidate(site)
      {
        kind:       "antenna",
        name:       site.name,
        state:      site.state,
        lat:        site.latitude,
        lng:        site.longitude,
        distance_m: Haversine.distance_m(@lat, @lng, site.latitude, site.longitude)
      }
    end
  end
end
