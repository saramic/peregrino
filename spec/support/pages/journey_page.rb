# frozen_string_literal: true

module Pages
  # Elements shared by every journey page — the header (logo, output toggle,
  # Interest/Spot shelves, Start-or-Pause/Restart) and the tab bar are
  # identical on all four routes.
  class JourneyPage < SitePrism::Page
    element :wordmark, "[data-testid='wordmark']"
    element :start_button, "[data-testid='start-button'] button"
    element :interest_shelf_trigger, "[data-testid='interest-shelf-trigger']"
    element :interest_shelf_done, "[data-testid='interest-shelf-done']"
    element :spot_shelf_trigger, "[data-testid='spot-shelf-trigger']"
    element :tab_bar, "[data-testid='tab-bar']"
    element :tab_overview, "[data-testid='tab-overview']"
    element :tab_call_history, "[data-testid='tab-call_history']"
    element :tab_queue, "[data-testid='tab-queue']"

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

    def spot(kind)
      find("[data-testid='spot-trigger-#{kind}']").click
    end

    def go_to_call_history
      tab_call_history.click
    end

    def go_to_queue
      tab_queue.click
    end
  end
end
