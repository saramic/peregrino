# frozen_string_literal: true

require_relative "journey_page"

module Pages
  class Overview < JourneyPage
    set_url Rails.application.routes.url_helpers.journey_overview_path

    element :journey_steps, "[data-testid='journey-steps']"
    element :retry_location_button, "[data-testid='retry-location']"
    element :whats_that_input, "[data-testid='whats-that-input']"

    def retry_location
      retry_location_button.click
    end

    def ask_whats_that(topic)
      whats_that_input.set(topic)
      whats_that_input.native.send_keys(:enter)
    end
  end
end
