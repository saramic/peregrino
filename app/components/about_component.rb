# frozen_string_literal: true

# "About" shelf — a static explainer of why Peregrino exists. No fetches,
# no state beyond open/closed, so about_controller.js only toggles the
# shelf and coordinates with the other shelves' mutual exclusion.
class AboutComponent < ViewComponent::Base
  def initialize(preview_state: :closed)
    @preview_state = preview_state.to_sym
  end

  def shelf_open? = @preview_state == :open
end
