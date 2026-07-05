# frozen_string_literal: true

require "rails_helper"

RSpec.describe JourneyHeaderComponent, type: :component do
  it "renders the Peregrino wordmark" do
    render_inline(described_class.new)

    expect(page).to have_css("[data-testid='wordmark']", text: "Peregrino")
  end

  it "shows the start button and hides audio controls before a journey starts" do
    render_inline(described_class.new(journey_started: false))

    expect(page).to have_css("[data-testid='start-button']:not(.hidden)")
    expect(page).to have_css("[data-testid='audio-controls'].hidden")
  end

  it "shows audio controls and hides the start button once a journey has started" do
    render_inline(described_class.new(journey_started: true))

    expect(page).to have_css("[data-testid='start-button'].hidden")
    expect(page).to have_css("[data-testid='audio-controls']:not(.hidden)")
    expect(page).to have_css("[data-journey-target='pauseLabel']", text: "Pause")
  end

  it "shows Resume and the play icon when previewing the paused state" do
    render_inline(described_class.new(journey_started: true, paused: true))

    expect(page).to have_css("[data-journey-target='pauseLabel']", text: "Resume")
    expect(page).to have_no_css("[data-journey-target='pauseIcon']:not(.hidden)")
    expect(page).to have_css("[data-journey-target='playIcon']:not(.hidden)")
  end

  it "renders the Snippets toggle in the interest shelf, off by default" do
    render_inline(described_class.new)

    expect(page).to have_css("[data-testid='snippet-toggle'][role='switch'][aria-checked='false'][data-checked='false']")
  end
end
