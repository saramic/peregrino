# frozen_string_literal: true

require "rails_helper"

RSpec.feature "Spotting a nearby ship, aircraft or antenna", :js do
  let(:start_screen) { Pages::StartScreen.new }

  it "shows spotted candidates for the kind the traveller picked" do
    stub_spot(kind: "ship", name: "PILOT 18", distance_m: 1372)

    When "user visits the app" do
      start_screen.load
    end

    And "the browser grants GPS" do
      grant_browser_geolocation(lat: -33.8688, lng: 151.2093)
    end

    And "user opens the spot shelf and taps Ship" do
      start_screen.open_spot_shelf
      start_screen.spot("ship")
    end

    Then "the spotted candidate is shown" do
      expect(page).to have_css("[data-testid='spot-result']")
      expect(page).to have_css("[data-spot-target='resultName']", text: "PILOT 18")
      expect(SpotterService).to have_received(:call).with(lat: -33.8688, lng: 151.2093, kind: "ship")
    end
  end

  it "requests the antenna kind when the Radio antenna button is tapped" do
    stub_spot(kind: "antenna", name: "Castlereagh King MC")

    When "user visits the app" do
      start_screen.load
    end

    And "the browser grants GPS" do
      grant_browser_geolocation(lat: -33.8688, lng: 151.2093)
    end

    And "user opens the spot shelf and taps Radio antenna" do
      start_screen.open_spot_shelf
      start_screen.spot("antenna")
    end

    Then "the antenna kind is requested" do
      expect(page).to have_css("[data-testid='spot-result']")
      expect(SpotterService).to have_received(:call).with(lat: -33.8688, lng: 151.2093, kind: "antenna")
    end
  end

  it "queues a spotted candidate for later playback" do
    stub_spot(kind: "ship", name: "PILOT 18", distance_m: 1372)

    When "user visits the app" do
      start_screen.load
    end

    And "the browser grants GPS" do
      grant_browser_geolocation(lat: -33.8688, lng: 151.2093)
    end

    And "user opens the spot shelf, taps Ship, then queues the result" do
      start_screen.open_spot_shelf
      start_screen.spot("ship")
      start_screen.queue_next_spot_result
    end

    Then "the result row is marked as queued" do
      expect(page).to have_css("[data-testid='spot-result'][data-queued='true']")
    end
  end

  it "shows an empty state when nothing is nearby" do
    stub_spot_unavailable

    When "user visits the app" do
      start_screen.load
    end

    And "the browser grants GPS" do
      grant_browser_geolocation(lat: -33.8688, lng: 151.2093)
    end

    And "user opens the spot shelf and taps Aircraft" do
      start_screen.open_spot_shelf
      start_screen.spot("plane")
    end

    Then "an empty-state message is shown" do
      expect(page).to have_css("[data-testid='spot-empty']")
    end
  end

  it "shows an error state when location can't be determined" do
    When "user visits the app" do
      start_screen.load
    end

    And "the browser denies GPS" do
      deny_browser_geolocation
    end

    And "user opens the spot shelf and taps Ship" do
      start_screen.open_spot_shelf
      start_screen.spot("ship")
    end

    Then "an error message is shown" do
      expect(page).to have_css("[data-testid='spot-error']")
    end
  end

  it "hides every tab while the interest shelf is open, and restores them on close" do
    When "user visits the app" do
      start_screen.load
    end

    And "user opens the interest shelf" do
      start_screen.open_interest_shelf
    end

    Then "the interest shelf tab is active, and every tab is unclickable" do
      # Tabs slide fully off-screen so none of them cover the open shelf's
      # content — check the state via its data attribute, not visibility.
      expect(page).to have_css("[data-testid='interest-shelf-trigger'][data-active='true']", visible: :all)
      expect { find("[data-testid='spot-shelf-trigger']", visible: :all).click }
        .to raise_error(Selenium::WebDriver::Error::ElementNotInteractableError)
    end

    When "user closes the interest shelf" do
      start_screen.close_interest_shelf
    end

    Then "the tabs are clickable again, and opening Spot works" do
      expect(page).to have_css("[data-testid='interest-shelf-trigger'][data-active='false']")
      start_screen.open_spot_shelf
      expect(page).to have_css("[data-testid='spot-shelf-trigger'][data-active='true']", visible: :all)
    end
  end
end
