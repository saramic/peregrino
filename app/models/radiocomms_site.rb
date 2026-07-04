# frozen_string_literal: true

class RadiocommsSite < ApplicationRecord
  has_many :radiocomms_devices,
    foreign_key: :acma_site_id, primary_key: :acma_site_id, inverse_of: :site

  METRES_PER_DEGREE_LAT = 111_320.0

  # Cheap bounding-box prefilter (no PostGIS available) — callers should
  # apply an exact haversine distance check to the results themselves.
  def self.near(lat:, lng:, radius_m:)
    delta = radius_m / METRES_PER_DEGREE_LAT
    where(latitude: (lat - delta)..(lat + delta), longitude: (lng - delta)..(lng + delta))
  end
end
