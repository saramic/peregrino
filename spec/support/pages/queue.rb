# frozen_string_literal: true

require_relative "journey_page"

module Pages
  class Queue < JourneyPage
    set_url Rails.application.routes.url_helpers.journey_queue_path

    element :placeholder, "[data-testid='queue-placeholder']"
  end
end
