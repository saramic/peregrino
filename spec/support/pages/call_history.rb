# frozen_string_literal: true

require_relative "journey_page"

module Pages
  class CallHistory < JourneyPage
    set_url Rails.application.routes.url_helpers.journey_call_history_path

    element :placeholder, "[data-testid='call-history-placeholder']"
  end
end
