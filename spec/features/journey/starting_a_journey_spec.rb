# frozen_string_literal: true

require "rails_helper"

RSpec.feature "Starting a journey", :js do
  let(:start_screen) { Pages::StartScreen.new }
  let(:overview_path) { Rails.application.routes.url_helpers.journey_overview_path }
  let(:root_path) { Rails.application.routes.url_helpers.root_path }

  it "shows a start screen with a single call to action" do
    When "user visits the app" do
      start_screen.load
    end

    Then "user sees the Peregrino wordmark and a start button" do
      expect(start_screen).to have_wordmark
      expect(start_screen).to have_start_button
    end
  end

  it "shows a progress list with step states after tapping Start" do
    stub_ip_geolocation(lat: -33.8688, lng: 151.2093)
    stub_locality(place: "Sydney")
    # Delays the (stubbed) narrative response. Without this, the real
    # NarrativeService hits a live LLM/Wikipedia API — how fast (or how fast
    # it *fails*, e.g. with no network access in CI) that resolves decides
    # whether the falcon is still "flying" by the time we check, making the
    # assertion below flaky. A plain instant stub swaps one race for
    # another: it resolves the whole chain faster than Capybara's own
    # WebDriver round trips for the preceding assertions, so the falcon can
    # already be "landed" before we get to look. A deliberate, generous
    # delay keeps it "flying" for a window we can reliably observe either way.
    allow(NarrativeService).to receive(:call) do
      sleep 1.5
      { place: "Sydney", summary: "Sydney is the capital city of New South Wales.", next_topics: [] }
    end

    When "user visits the app" do
      start_screen.load
    end

    And "the browser grants GPS location" do
      grant_browser_geolocation(lat: -33.8688, lng: 151.2093)
    end

    And "user taps Start" do
      start_screen.start
    end

    Then "the browser navigates to the Overview tab" do
      expect(page).to have_current_path(overview_path)
    end

    And "the progress list appears" do
      expect(page).to have_css("[data-testid='journey-steps']")
    end

    And "the falcon is flying while data loads" do
      expect(page).to have_css("[data-journey-target='falcon'][data-status='flying']")
    end

    And "the combined location/topic step completes with coordinates and locality" do
      expect(page).to have_css("[data-overview-target='locationIcon'][data-status='done']")
      expect(page).to have_text("-33.8688")
      expect(page).to have_text("Sydney")
    end
  end

  it "displays GPS coordinates when the user grants location" do
    When "user visits the app" do
      start_screen.load
    end

    And "the browser grants GPS location" do
      grant_browser_geolocation(lat: -33.8688, lng: 151.2093)
    end

    And "user taps Start" do
      start_screen.start
    end

    Then "user sees their GPS coordinates" do
      expect(page).to have_text("-33.8688")
      expect(page).to have_text("151.2093")
      expect(page).to have_text("GPS")
    end
  end

  it "fetches a narrative, queues audio, and can fall back to text mode" do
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

    And "user taps Start" do
      start_screen.start
    end

    Then "the combined location/topic step completes and shows the place name" do
      expect(page).to have_css("[data-overview-target='locationIcon'][data-status='done']")
      expect(page).to have_text("Sydney")
    end

    And "the falcon lands, signaling the story is ready" do
      expect(page).to have_css("[data-journey-target='falcon'][data-status='landed']")
    end

    And "the Start button is replaced by audio controls" do
      expect(page).to have_no_css("[data-testid='start-button']", visible: :visible)
      expect(page).to have_css("[data-testid='audio-controls']", visible: :visible)
      expect(page).to have_button("Pause")
      expect(page).to have_button("Restart")
    end

    When "user switches the output toggle to text mode" do
      find("[data-journey-target='outputToggle']").click
    end

    Then "the queued narrative appears as text instead of speech" do
      expect(page).to have_css(
        "[data-overview-target='narrativeText']",
        text: "capital city of New South Wales",
        visible: :visible
      )
    end
  end

  it "pauses and resumes the narrative" do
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

    And "user taps Start and audio controls appear" do
      start_screen.start
      expect(page).to have_button("Pause")
    end

    When "user taps Pause" do
      click_button "Pause"
    end

    Then "the button changes to Resume" do
      expect(page).to have_button("Resume")
      expect(page).to have_no_button("Pause")
    end

    When "user taps Resume" do
      click_button "Resume"
    end

    Then "the button changes back to Pause" do
      expect(page).to have_button("Pause")
      expect(page).to have_no_button("Resume")
    end
  end

  it "returns to the landing page when Restart is tapped" do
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

    And "user taps Start and audio controls appear" do
      start_screen.start
      expect(page).to have_button("Restart")
    end

    When "user taps Restart" do
      click_button "Restart"
    end

    Then "the browser navigates back to the landing page" do
      expect(page).to have_current_path(root_path)
    end

    And "the start screen is shown again with no progress list" do
      expect(page).to have_css("[data-testid='start-button']", visible: :visible)
      expect(page).to have_no_css("[data-testid='audio-controls']", visible: :visible)
      expect(page).to have_no_css("[data-testid='journey-steps']")
    end
  end

  it "shows a re-request location button after location is resolved" do
    stub_ip_geolocation(lat: -33.8688, lng: 151.2093)
    stub_locality(place: "Sydney")

    When "user visits the app" do
      start_screen.load
    end

    And "the browser grants GPS location" do
      grant_browser_geolocation(lat: -33.8688, lng: 151.2093)
    end

    And "user taps Start" do
      start_screen.start
    end

    Then "a Re-locate button appears alongside the coordinates" do
      expect(page).to have_css("[data-overview-target='locationIcon'][data-status='done']")
      expect(page).to have_button("Re-locate")
    end

    When "user taps Re-locate" do
      click_button "Re-locate"
    end

    Then "the location step resolves again with a fresh position" do
      expect(page).to have_css("[data-overview-target='locationIcon'][data-status='done']")
      expect(page).to have_button("Re-locate")
    end
  end

  it "falls back to IP geolocation when GPS is denied" do
    stub_ip_geolocation(lat: -27.4698, lng: 153.0251)

    When "user visits the app" do
      start_screen.load
    end

    And "the browser denies GPS location" do
      deny_browser_geolocation
    end

    And "user taps Start" do
      start_screen.start
    end

    Then "user sees their IP-derived coordinates" do
      expect(page).to have_text("-27.4698")
      expect(page).to have_text("153.0251")
      expect(page).to have_text("IP")
    end
  end

  it "falls back to Melbourne when GPS is denied and IP lookup fails" do
    stub_ip_geolocation_unavailable

    When "user visits the app" do
      start_screen.load
    end

    And "the browser denies GPS location" do
      deny_browser_geolocation
    end

    And "user taps Start" do
      start_screen.start
    end

    Then "user sees the Melbourne fallback coordinates" do
      expect(page).to have_text("-37.8136")
      expect(page).to have_text("144.9631")
      expect(page).to have_text("Melbourne default")
    end
  end
end
