# frozen_string_literal: true

require "rails_helper"

RSpec.feature "Choosing shorter, snippet-length stories", :js do
  let(:start_screen) { Pages::StartScreen.new }

  it "passes snippet mode through to the narrative service once turned on" do
    stub_ip_geolocation(lat: -33.8688, lng: 151.2093)
    stub_narrative(
      place: "Sydney",
      summary: "Sydney is the capital city of New South Wales."
    )

    When "user visits the app" do
      start_screen.load
    end

    And "the browser grants GPS and speech is mocked" do
      grant_browser_geolocation(lat: -33.8688, lng: 151.2093)
      stub_speech_synthesis
    end

    And "user opens the interest shelf and turns on Snippets" do
      start_screen.open_interest_shelf
      start_screen.toggle_snippet_mode
      start_screen.close_interest_shelf
    end

    And "user taps Start" do
      start_screen.start
    end

    Then "the narrative service is called with snippet mode on" do
      expect(page).to have_css("[data-journey-target='falcon'][data-status='landed']")
      expect(NarrativeService).to have_received(:call).with(hash_including(snippet: true))
    end
  end

  it "defaults to full-length narration when Snippets is left off" do
    stub_ip_geolocation(lat: -33.8688, lng: 151.2093)
    stub_narrative(
      place: "Sydney",
      summary: "Sydney is the capital city of New South Wales."
    )

    When "user visits the app" do
      start_screen.load
    end

    And "the browser grants GPS and speech is mocked" do
      grant_browser_geolocation(lat: -33.8688, lng: 151.2093)
      stub_speech_synthesis
    end

    And "user taps Start without touching the Snippets toggle" do
      start_screen.start
    end

    Then "the narrative service is called with snippet mode off" do
      expect(page).to have_css("[data-journey-target='falcon'][data-status='landed']")
      expect(NarrativeService).to have_received(:call).with(hash_including(snippet: false))
    end
  end

  it "shows the toggle switched on after tapping it" do
    When "user visits the app" do
      start_screen.load
    end

    And "user opens the interest shelf" do
      start_screen.open_interest_shelf
    end

    Then "the Snippets toggle starts off" do
      expect(page).to have_css("[data-testid='snippet-toggle'][data-checked='false']")
    end

    When "user taps the Snippets toggle" do
      start_screen.toggle_snippet_mode
    end

    Then "the Snippets toggle switches on" do
      expect(page).to have_css("[data-testid='snippet-toggle'][data-checked='true'][aria-checked='true']")
    end
  end
end
