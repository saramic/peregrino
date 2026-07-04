# frozen_string_literal: true

module SpotterAdapters
  module Haversine
    EARTH_RADIUS_M = 6_371_000.0

    def self.distance_m(lat1, lng1, lat2, lng2)
      rad = Math::PI / 180.0
      dlat = (lat2 - lat1) * rad
      dlng = (lng2 - lng1) * rad
      a = Math.sin(dlat / 2)**2 +
          Math.cos(lat1 * rad) * Math.cos(lat2 * rad) * Math.sin(dlng / 2)**2
      EARTH_RADIUS_M * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a))
    end
  end
end
