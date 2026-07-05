# frozen_string_literal: true

require_relative "journey_page"

module Pages
  class StartScreen < JourneyPage
    set_url Rails.application.routes.url_helpers.root_path
  end
end
