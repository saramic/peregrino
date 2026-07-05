# frozen_string_literal: true

require "rails_helper"

RSpec.feature "Navigating the journey page tabs", :js do
  let(:start_screen) { Pages::StartScreen.new }
  let(:overview) { Pages::Overview.new }
  let(:call_history) { Pages::CallHistory.new }
  let(:queue) { Pages::Queue.new }

  it "shows the tab bar disabled on the landing page, before a journey starts" do
    When "user visits the app" do
      start_screen.load
    end

    Then "the tab bar is visible but its tabs aren't links" do
      expect(start_screen).to have_tab_bar
      expect(page).to have_no_css("a[data-testid='tab-overview']")
      expect(page).to have_css("span[data-testid='tab-overview']")
    end
  end

  it "moves between Overview, Waypoints and Queue once a journey has started, keeping the header intact" do
    stub_ip_geolocation(lat: -33.8688, lng: 151.2093)
    stub_narrative(place: "Sydney", summary: "Sydney is the capital city of New South Wales.")

    When "user visits the app and starts a journey" do
      start_screen.load
      grant_browser_geolocation(lat: -33.8688, lng: 151.2093)
      start_screen.start
    end

    Then "user lands on the Overview tab with it underlined" do
      expect(page).to have_current_path(Rails.application.routes.url_helpers.journey_overview_path)
      expect(page).to have_css("a[data-testid='tab-overview'][aria-current='page']")
    end

    When "user taps the Waypoints tab" do
      overview.go_to_call_history
    end

    Then "user sees the Waypoints placeholder, with Waypoints underlined" do
      expect(page).to have_current_path(Rails.application.routes.url_helpers.journey_call_history_path)
      expect(call_history).to have_placeholder
      expect(page).to have_css("a[data-testid='tab-call_history'][aria-current='page']")
      expect(call_history).to have_wordmark
    end

    When "user taps the Queue tab" do
      call_history.go_to_queue
    end

    Then "user sees the Queue placeholder, with Queue underlined" do
      expect(page).to have_current_path(Rails.application.routes.url_helpers.journey_queue_path)
      expect(queue).to have_placeholder
      expect(page).to have_css("a[data-testid='tab-queue'][aria-current='page']")
    end

    And "the header's audio controls are still showing, since the journey never restarted" do
      expect(page).to have_css("[data-testid='audio-controls']", visible: :visible)
    end
  end
end
