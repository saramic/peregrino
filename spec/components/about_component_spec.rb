# frozen_string_literal: true

require "rails_helper"

RSpec.describe AboutComponent, type: :component do
  it "renders the trigger tab but keeps the shelf closed by default" do
    render_inline(described_class.new)

    expect(page).to have_css("[data-testid='about-shelf-trigger']")
    expect(page).to have_css("[data-about-target='shelf'].translate-x-full")
  end

  it "opens the shelf when previewing the open state" do
    render_inline(described_class.new(preview_state: :open))

    expect(page).to have_css("[data-about-target='shelf'].translate-x-0")
  end

  it "explains why Peregrino exists" do
    render_inline(described_class.new)

    expect(page).to have_css("h2", text: "Why we built Peregrino")
    expect(page).to have_text("Understanding people starts with understanding their stories.")
    expect(page).to have_text("Boston University IMPACT (2022)")
  end
end
