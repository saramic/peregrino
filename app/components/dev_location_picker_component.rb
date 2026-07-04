# frozen_string_literal: true

class DevLocationPickerComponent < ViewComponent::Base
  def initialize(preview_state: nil)
    @preview_state = preview_state&.to_sym
  end

  # TEMPORARY: exposed in production behind SHOW_DEV_LOCATION_PICKER while
  # we need to spoof locations there for the time being. Unset the env var
  # (or delete this clause) once that's no longer needed — this hands any
  # visitor a client-side GPS override, which is fine for our own poking
  # around but isn't something we want on indefinitely.
  def render?
    Rails.env.development? || @preview_state.present? || ENV["SHOW_DEV_LOCATION_PICKER"] == "true"
  end

  def shelf_open?
    @preview_state == :shelf_open
  end

  def override_active?
    %i[override_active shelf_open].include?(@preview_state)
  end

  def preview_lat = -33.8688
  def preview_lng = 151.2093
end
