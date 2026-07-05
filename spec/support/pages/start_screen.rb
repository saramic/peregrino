# frozen_string_literal: true

require_relative "journey_page"

module Pages
  class StartScreen < JourneyPage
    set_url Rails.application.routes.url_helpers.root_path

    element :wordmark, "[data-testid='wordmark']"
    element :start_button, "[data-testid='start-button'] button"
    element :journey_steps, "[data-testid='journey-steps']"
    element :interest_shelf_trigger, "[data-testid='interest-shelf-trigger']"
    element :interest_shelf_done, "[data-testid='interest-shelf-done']"
    element :spot_shelf_trigger, "[data-testid='spot-shelf-trigger']"
    element :queue_shelf_trigger, "[data-testid='queue-shelf-trigger']"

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

    def queue_next_spot_result
      find("[data-testid='spot-result'] [data-testid='spot-queue-next']").click
    end

    def open_queue_shelf
      queue_shelf_trigger.click
    end

    def skip_pending_queue_item
      find("[data-testid='queue-pending-item'] [data-testid='queue-skip-pending']").click
    end

    def queue_next_topic_end(topic)
      find("[data-topic='#{topic}'] [data-testid='topic-queue-end']").click
    end

    def dismiss_topic(topic)
      find("[data-topic='#{topic}'] [data-testid='topic-dismiss']").click
    end
  end
end
