# frozen_string_literal: true

module SpotterAdapters
  # Finds the nearest ACMA-licensed radiocommunications site (tower, mast,
  # rooftop installation) from the locally synced RadiocommsSite table, along
  # with its most prominent registered transmitters (service, frequency,
  # power, antenna kind and height).
  class AntennaAdapter
    RADIUS_M       = 1_500
    MAX_DEVICES    = 5
    MAX_CANDIDATES = 5

    def self.call(lat:, lng:)
      new(lat:, lng:).call
    end

    def initialize(lat:, lng:)
      @lat = lat
      @lng = lng
    end

    def call
      RadiocommsSite.near(lat: @lat, lng: @lng, radius_m: RADIUS_M)
        .filter_map { |site| build_candidate(site) }
        .select { |candidate| candidate[:distance_m] <= RADIUS_M }
        .sort_by { |candidate| candidate[:distance_m] }
        .first(MAX_CANDIDATES)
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
        distance_m: Haversine.distance_m(@lat, @lng, site.latitude, site.longitude),
        devices:    nearby_devices(site)
      }
    end

    # Tallest-first — the most visually prominent transmitters are the most
    # useful ones to describe to someone looking up at the tower.
    def nearby_devices(site)
      site.radiocomms_devices
        .includes(:antenna, licence: :client)
        .order(Arel.sql("height DESC NULLS LAST"))
        .limit(MAX_DEVICES)
        .map { |device| describe_device(device) }
    end

    def describe_device(device)
      {
        service:       device.service_name,
        frequency_mhz: device.frequency && (device.frequency / 1_000_000.0).round(2),
        power:         power_description(device),
        height_m:      device.height,
        antenna_type:  device.antenna&.antenna_type,
        licensee:      device.licence&.client&.licencee
      }.compact
    end

    # Raw transmitter power isn't always recorded (common for spectrum
    # licences) — EIRP is the next best "how strong is it" figure available.
    def power_description(device)
      if device.transmitter_power
        "#{device.transmitter_power}#{device.transmitter_power_unit}"
      elsif device.eirp
        "#{device.eirp}#{device.eirp_unit} EIRP"
      end
    end
  end
end
