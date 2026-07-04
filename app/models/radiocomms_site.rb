# frozen_string_literal: true

class RadiocommsSite < ApplicationRecord
  METRES_PER_DEGREE_LAT = 111_320.0

  # Cheap bounding-box prefilter (no PostGIS available) — callers should
  # apply an exact haversine distance check to the results themselves.
  def self.near(lat:, lng:, radius_m:)
    delta = radius_m / METRES_PER_DEGREE_LAT
    where(latitude: (lat - delta)..(lat + delta), longitude: (lng - delta)..(lng + delta))
  end
end
