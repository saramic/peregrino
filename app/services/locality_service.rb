# frozen_string_literal: true

require "net/http"

class LocalityService
  NOMINATIM_BASE = "https://nominatim.openstreetmap.org"
  USER_AGENT     = "Peregrino/0.1 (github.com/saramic/peregrino)"
  OPEN_TIMEOUT   = 3
  READ_TIMEOUT   = 8

  def self.call(lat:, lng:)
    new(lat:, lng:).call
  end

  def initialize(lat:, lng:)
    @lat = lat
    @lng = lng
  end

  # zoom=14 asks Nominatim for town/suburb-level resolution rather than its
  # default building-level lookup. At building level, Australia's postal
  # addressing tags rural addresses with a distant "city" (e.g. a house near
  # Bunyip, VIC comes back tagged city: "Melbourne", ~80km away) — zoom=14
  # returns the actual enclosing town/suburb instead.
  ZOOM = 14

  def call
    data = fetch_json(URI("#{NOMINATIM_BASE}/reverse?lat=#{@lat}&lon=#{@lng}&format=json&zoom=#{ZOOM}"))
    return nil unless data

    addr = data["address"] || {}
    # Prefer named places over administrative areas; never use road names.
    # data["name"] from Nominatim is often the nearest road in rural areas —
    # falling back to county/state gives far better Wikipedia/LLM results.
    place = addr["city"]          ||
            addr["town"]          ||
            addr["village"]       ||
            addr["hamlet"]        ||
            addr["locality"]      ||
            addr["suburb"]        ||
            addr["municipality"]  ||
            addr["county"]        ||
            addr["state_district"]||
            addr["state"]
    return nil unless place

    { place:, address: addr }
  end

  private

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
