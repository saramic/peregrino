# frozen_string_literal: true

module Pages
  class StartScreen < SitePrism::Page
    set_url Rails.application.routes.url_helpers.root_path

    element :wordmark, "[data-testid='wordmark']"
    element :start_button, "[data-testid='start-button'] button"
    element :journey_steps, "[data-testid='journey-steps']"
    element :interest_shelf_trigger, "[data-testid='interest-shelf-trigger']"
    element :interest_shelf_done, "[data-testid='interest-shelf-done']"

    def start
      start_button.click
    end

    def open_interest_shelf
      interest_shelf_trigger.click
    end

    def close_interest_shelf
      interest_shelf_done.click
    end

    def select_interest(code)
      find("[data-interest='#{code}']").click
    end
  end
end
