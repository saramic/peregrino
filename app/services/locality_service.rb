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

  # zoom=15 asks Nominatim for suburb/town-level resolution rather than its
  # default building-level lookup. At building level, Australia's postal
  # addressing tags rural addresses with a distant "city" (e.g. a house near
  # Bunyip, VIC comes back tagged city: "Melbourne", ~80km away) — but a
  # dense metro suburb (e.g. Mosman, in Sydney) needs a level finer than
  # zoom=14 to get a "suburb" field at all, or it truncates to a city-wide
  # "borough" and the same city-not-suburb problem reappears. zoom=15 is the
  # one value that keeps both a rural "town" and a metro "suburb" in the
  # response — checked against Bunyip VIC, Mosman NSW, Sydney/Melbourne/
  # Brisbane CBDs, and Bermagui NSW.
  ZOOM = 15

  def call
    data = fetch_json(URI("#{NOMINATIM_BASE}/reverse?lat=#{@lat}&lon=#{@lng}&format=json&zoom=#{ZOOM}"))
    return nil unless data

    addr = data["address"] || {}
    # Prefer the most specific named place over broader administrative
    # areas — a dense metro address carries both e.g. suburb: "Mosman" and
    # city: "Sydney", and the suburb is the more useful, locally-relevant
    # name for a travel narrator to build a story around. Never use road
    # names — data["name"] from Nominatim is often the nearest road in
    # rural areas, so we skip straight to the address hierarchy instead.
    place = addr["suburb"]        ||
            addr["village"]       ||
            addr["town"]          ||
            addr["hamlet"]        ||
            addr["locality"]      ||
            addr["neighbourhood"] ||
            addr["city_district"] ||
            addr["borough"]       ||
            addr["municipality"]  ||
            addr["city"]          ||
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
