# frozen_string_literal: true

require "rails_helper"

RSpec.feature "Learning why Peregrino exists", :js do
  let(:start_screen) { Pages::StartScreen.new }

  it "opens the About shelf and shows the explainer" do
    When "user visits the app" do
      start_screen.load
    end

    And "user opens the About shelf" do
      start_screen.open_about_shelf
    end

    Then "the explainer is shown" do
      expect(page).to have_css("h2", text: "Why we built Peregrino")
      expect(page).to have_text("Understanding people starts with understanding their stories.")
    end
  end

  it "hides every other tab while the About shelf is open" do
    When "user visits the app" do
      start_screen.load
    end

    And "user opens the About shelf" do
      start_screen.open_about_shelf
    end

    Then "the interest tab is no longer clickable" do
      expect { find("[data-testid='interest-shelf-trigger']", visible: :all).click }
        .to raise_error(Selenium::WebDriver::Error::ElementNotInteractableError)
    end
  end
end
