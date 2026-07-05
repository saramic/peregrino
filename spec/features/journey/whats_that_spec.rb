# frozen_string_literal: true

require "rails_helper"

RSpec.feature "Asking What's that? about a word heard in passing", :js do
  let(:start_screen) { Pages::StartScreen.new }
  let(:overview) { Pages::Overview.new }

  it "refines the narrative around free-text the traveller typed" do
    stub_narrative(
      place: "Sydney",
      summary: "Sydney is the capital city of New South Wales.",
      next_topics: [ "The Opera House" ]
    )

    When "user visits the app, starts a journey, and hears the first story" do
      start_screen.load
      grant_browser_geolocation(lat: -33.8688, lng: 151.2093)
      stub_speech_synthesis
      start_screen.start
      expect(page).to have_css("[data-journey-target='falcon'][data-status='landed']")
    end

    And "the narrative service is re-stubbed for the follow-up" do
      allow(NarrativeService).to receive(:call).and_return(
        place: "Sydney", summary: "Cheese has a surprising history here.", next_topics: []
      )
    end

    And "user asks What's that? about a word they heard" do
      overview.ask_whats_that("cheese")
    end

    Then "the topic detail shows what was asked, and the falcon lands again" do
      expect(page).to have_css("[data-overview-target='topicDetail']", text: "cheese")
      expect(page).to have_css("[data-journey-target='falcon'][data-status='landed']")
    end

    And "the narrative service is called with the typed topic and prior narrative" do
      expect(NarrativeService).to have_received(:call).with(
        hash_including(topic: "cheese", previous_narrative: "Sydney is the capital city of New South Wales.")
      )
    end

    And "the input is cleared for the next question" do
      expect(overview.whats_that_input.value).to eq("")
    end
  end

  it "ignores an empty submission" do
    stub_narrative(
      place: "Sydney",
      summary: "Sydney is the capital city of New South Wales."
    )

    When "user visits the app, starts a journey, and hears the first story" do
      start_screen.load
      grant_browser_geolocation(lat: -33.8688, lng: 151.2093)
      stub_speech_synthesis
      start_screen.start
      expect(page).to have_css("[data-journey-target='falcon'][data-status='landed']")
    end

    And "user submits the What's that? box empty" do
      overview.ask_whats_that("")
    end

    Then "no new narrative request is made beyond the original one" do
      expect(NarrativeService).to have_received(:call).once
    end
  end
end
