# frozen_string_literal: true

module Pages
  class StartScreen < SitePrism::Page
    set_url Rails.application.routes.url_helpers.root_path

    element :wordmark, "[data-testid='wordmark']"
    element :start_button, "[data-testid='start-button'] button"
    element :journey_steps, "[data-testid='journey-steps']"
    element :interest_shelf_trigger, "[data-testid='interest-shelf-trigger']"
    element :interest_shelf_done, "[data-testid='interest-shelf-done']"
    element :spot_shelf_trigger, "[data-testid='spot-shelf-trigger']"
    element :spot_trigger, "[data-testid='spot-trigger']"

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

    def open_spot_shelf
      spot_shelf_trigger.click
    end

    def spot
      spot_trigger.click
    end
  end
end
