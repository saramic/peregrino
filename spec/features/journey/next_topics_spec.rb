# frozen_string_literal: true

require "rails_helper"

RSpec.feature "Queuing and dismissing next topics", :js do
  let(:start_screen) { Pages::StartScreen.new }

  it "queues a next topic without narrating it immediately" do
    stub_narrative(
      place: "Sydney",
      summary: "Sydney is the capital city of New South Wales.",
      next_topics: [ "The Sydney Opera House" ]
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

    Then "a next-topic chip is shown" do
      expect(page).to have_css("[data-topic='The Sydney Opera House']")
    end

    When "the traveller queues that topic instead of exploring it immediately" do
      start_screen.queue_next_topic_end("The Sydney Opera House")
    end

    Then "the chip is marked queued without a second narrate call happening yet" do
      expect(page).to have_css("[data-topic='The Sydney Opera House'][data-queued='true']")
      expect(NarrativeService).to have_received(:call).once
    end
  end

  it "dismisses a next topic chip" do
    stub_narrative(
      place: "Sydney",
      summary: "Sydney is the capital city of New South Wales.",
      next_topics: [ "The Sydney Opera House" ]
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

    When "the traveller dismisses the topic" do
      start_screen.dismiss_topic("The Sydney Opera House")
    end

    Then "the chip is removed" do
      expect(page).to have_no_css("[data-topic='The Sydney Opera House']")
    end
  end
end
