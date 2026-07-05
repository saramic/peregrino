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
    element :spot_shelf_close, "[data-testid='spot-shelf-close']"
    element :about_shelf_trigger, "[data-testid='about-shelf-trigger']"
    element :snippet_toggle, "[data-testid='snippet-toggle']"
    element :tab_bar, "[data-testid='tab-bar']"
    element :tab_overview, "[data-testid='tab-overview']"
    element :tab_call_history, "[data-testid='tab-call_history']"
    element :tab_queue, "[data-testid='tab-queue']"

    def start
      start_button.click
    end

    # The shelf slides in over a 300ms CSS transition — clicking a wedge
    # before it settles hands Selenium a moving target, and its coordinate
    # click can land just outside a wedge's polygon (more likely now that
    # there are more, narrower wedges). Waiting it out avoids that flake.
    SHELF_TRANSITION_SETTLE = 0.7

    def open_interest_shelf
      interest_shelf_trigger.click
      sleep SHELF_TRANSITION_SETTLE
    end

    def close_interest_shelf
      interest_shelf_done.click
    end

    def select_interest(code)
      find("[data-interest='#{code}']").click
    end

    def toggle_snippet_mode
      snippet_toggle.click
    end

    def open_spot_shelf
      spot_shelf_trigger.click
      sleep SHELF_TRANSITION_SETTLE
    end

    def spot(kind)
      find("[data-testid='spot-trigger-#{kind}']").click
    end

    def close_spot_shelf
      spot_shelf_close.click
      sleep SHELF_TRANSITION_SETTLE
    end

    def open_about_shelf
      about_shelf_trigger.click
      sleep SHELF_TRANSITION_SETTLE
    end

    def go_to_call_history
      tab_call_history.click
    end

    def go_to_queue
      tab_queue.click
    end
  end
end
