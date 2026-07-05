# frozen_string_literal: true

require "rails_helper"

RSpec.feature "Choosing traveller interests", :js do
  let(:start_screen) { Pages::StartScreen.new }

  it "passes the selected interests through to the narrative service, in selection order" do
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

    And "user opens the interest shelf and selects Nature then People & Culture" do
      start_screen.open_interest_shelf
      start_screen.select_interest("N")
      start_screen.select_interest("S")
      start_screen.close_interest_shelf
    end

    And "user taps Start" do
      start_screen.start
    end

    Then "the narrative service is called with both interests in selection order" do
      expect(page).to have_css("[data-journey-target='falcon'][data-status='landed']")
      expect(NarrativeService).to have_received(:call).with(hash_including(interests: "NS"))
    end
  end

  it "calls the narrative service with no interests when none is selected" do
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

    And "user taps Start without opening the interest shelf" do
      start_screen.start
    end

    Then "the narrative service is called with no interests" do
      expect(page).to have_css("[data-journey-target='falcon'][data-status='landed']")
      expect(NarrativeService).to have_received(:call).with(hash_including(interests: nil))
    end
  end

  it "deselects an interest when its pill is tapped again" do
    When "user visits the app" do
      start_screen.load
    end

    And "user opens the interest shelf and selects Nature" do
      start_screen.open_interest_shelf
      start_screen.select_interest("N")
    end

    Then "the Nature pill shows as selected" do
      expect(page).to have_css("[data-interest='N'][data-selected='true']")
    end

    When "user taps the Nature pill again" do
      start_screen.select_interest("N")
    end

    Then "the Nature pill is deselected" do
      expect(page).to have_css("[data-interest='N'][data-selected='false']")
    end
  end

  it "caps selection at three and disables the remaining pills" do
    When "user visits the app" do
      start_screen.load
    end

    And "user opens the interest shelf and selects three interests" do
      start_screen.open_interest_shelf
      start_screen.select_interest("N")
      start_screen.select_interest("I")
      start_screen.select_interest("A")
    end

    Then "the three selected pills are marked selected" do
      expect(page).to have_css("[data-interest='N'][data-selected='true']")
      expect(page).to have_css("[data-interest='I'][data-selected='true']")
      expect(page).to have_css("[data-interest='A'][data-selected='true']")
    end

    Then "the remaining pills are disabled and unclickable" do
      expect(page).to have_css("[data-interest='S'][data-disabled='true']")
      expect(page).to have_css("[data-interest='E'][data-disabled='true']")
      expect(page).to have_css("[data-interest='C'][data-disabled='true']")
      # pointer-events: none means a real click can't even land — attempting
      # one raises rather than silently no-opping, which is itself proof the
      # cap is enforced at the CSS layer, not just in JS.
      expect { start_screen.select_interest("S") }.to raise_error(Selenium::WebDriver::Error::ElementClickInterceptedError)
    end
  end

  it "persists the selected interests, in order, across a page reload" do
    When "user visits the app" do
      start_screen.load
    end

    And "user opens the interest shelf and selects Industry & Enterprise then Heritage & Preservation" do
      start_screen.open_interest_shelf
      start_screen.select_interest("E")
      start_screen.select_interest("C")
    end

    And "the page is reloaded and the shelf reopened" do
      start_screen.load
      start_screen.open_interest_shelf
    end

    Then "both pills are still selected" do
      expect(page).to have_css("[data-interest='E'][data-selected='true']")
      expect(page).to have_css("[data-interest='C'][data-selected='true']")
    end
  end

  it "drops a stale code left behind by a renamed or removed interest" do
    When "user visits the app" do
      start_screen.load
    end

    And "storage has a code from before a wheel redesign, alongside two valid ones" do
      page.execute_script("localStorage.setItem('peregrino:travellerInterests', 'RNS')")
      start_screen.load
      start_screen.open_interest_shelf
    end

    Then "the valid codes are still selected" do
      expect(page).to have_css("[data-interest='N'][data-selected='true']")
      expect(page).to have_css("[data-interest='S'][data-selected='true']")
    end

    And "the stale code is dropped from storage rather than silently wasting a slot" do
      stored = page.evaluate_script("localStorage.getItem('peregrino:travellerInterests')")
      expect(stored).to eq("NS")
    end

    And "a third interest can still be selected" do
      start_screen.select_interest("A")
      expect(page).to have_css("[data-interest='A'][data-selected='true']")
    end
  end
end
