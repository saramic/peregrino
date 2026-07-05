# frozen_string_literal: true

require "rails_helper"

RSpec.describe OverviewComponent, type: :component do
  it "renders the journey steps list" do
    render_inline(described_class.new)

    expect(page).to have_css("[data-testid='journey-steps']")
  end

  it "shows the location spinner while locating" do
    render_inline(described_class.new(preview_state: :locating))

    expect(page).to have_css("[data-overview-target='locationIcon'][data-status='active']")
    expect(page).to have_no_css("[data-overview-target='locationDetail']:not(.hidden)")
  end

  it "shows coordinates once located" do
    render_inline(described_class.new(preview_state: :located, location_detail: "-33.8688, 151.2093  ·  GPS"))

    expect(page).to have_css("[data-overview-target='locationIcon'][data-status='active']")
    expect(page).to have_css("[data-overview-target='locationDetail']", text: "-33.8688, 151.2093")
  end

  it "marks the step done and shows the topic once a place is proposed" do
    render_inline(described_class.new(preview_state: :proposed, topic_detail: "Sydney"))

    expect(page).to have_css("[data-overview-target='locationIcon'][data-status='done']")
    expect(page).to have_css("[data-overview-target='topicDetail']", text: "Sydney")
  end

  it "renders the What's that? quick-search above the next-topic chips" do
    render_inline(described_class.new)

    expect(page).to have_css("[data-testid='whats-that-input']")
    expect(page).to have_css("form[data-overview-target='whatsThatForm'] + [data-overview-target='nextTopicsContainer']")
  end
end
