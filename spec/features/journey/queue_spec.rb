# frozen_string_literal: true

require "rails_helper"

RSpec.feature "Playback queue", :js do
  let(:start_screen) { Pages::StartScreen.new }

  it "adds a spotted candidate to the queue and lets it be skipped" do
    stub_spot(kind: "ship", name: "PILOT 18", distance_m: 1372)

    When "user visits the app" do
      start_screen.load
    end

    And "the browser grants GPS" do
      grant_browser_geolocation(lat: -33.8688, lng: 151.2093)
    end

    And "user spots a ship and queues it" do
      start_screen.open_spot_shelf
      start_screen.spot("ship")
      start_screen.queue_next_spot_result
    end

    And "user closes the spot shelf and opens the queue shelf" do
      # Tabs are inert while any shelf is open (see the global
      # :has(.shelf-panel:not(.translate-x-full)) rule) — the previous
      # shelf has to be explicitly closed before another tab is clickable.
      start_screen.close_spot_shelf
      start_screen.open_queue_shelf
    end

    Then "the ship appears in the up-next list" do
      expect(page).to have_css("[data-testid='queue-pending-item']", text: "PILOT 18")
    end

    When "the traveller skips it" do
      start_screen.skip_pending_queue_item
    end

    Then "it moves into history as skipped" do
      expect(page).to have_no_css("[data-testid='queue-pending-item']")
      expect(page).to have_css("[data-testid='queue-history-item']", text: "PILOT 18")
      expect(page).to have_css("[data-testid='queue-history-item']", text: "Skipped")
    end
  end
end
