# frozen_string_literal: true

class DevLocationPickerComponent < ViewComponent::Base
  def initialize(preview_state: nil)
    @preview_state = preview_state&.to_sym
  end

  def render?
    Rails.env.development? || @preview_state.present?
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
