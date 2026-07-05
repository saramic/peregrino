# frozen_string_literal: true

require_relative "journey_page"

module Pages
  class Overview < JourneyPage
    set_url Rails.application.routes.url_helpers.journey_overview_path

    element :journey_steps, "[data-testid='journey-steps']"
    element :retry_location_button, "[data-testid='retry-location']"

    def retry_location
      retry_location_button.click
    end
  end
end
