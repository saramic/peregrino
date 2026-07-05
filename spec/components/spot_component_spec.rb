# frozen_string_literal: true

require "rails_helper"

RSpec.describe SpotComponent, type: :component do
  it "renders the trigger tab but keeps the shelf closed by default" do
    render_inline(described_class.new)

    expect(page).to have_css("[data-testid='spot-shelf-trigger']")
    expect(page).to have_css("[data-spot-target='shelf'].translate-x-full")
  end

  it "renders a separate trigger button for each kind" do
    render_inline(described_class.new)

    expect(page).to have_css("[data-testid='spot-trigger-ship'][data-kind='ship']", text: "Ship")
    expect(page).to have_css("[data-testid='spot-trigger-plane'][data-kind='plane']", text: "Aircraft")
    expect(page).to have_css("[data-testid='spot-trigger-antenna'][data-kind='antenna']", text: "Radio antenna")
  end

  it "opens the shelf when previewing the open state" do
    render_inline(described_class.new(preview_state: :open))

    expect(page).to have_css("[data-spot-target='shelf'].translate-x-0")
  end

  it "shows the loading status when previewing the loading state" do
    render_inline(described_class.new(preview_state: :loading))

    expect(page).to have_css("[data-testid='spot-status']", text: "Looking around")
    expect(page).to have_no_css("[data-spot-target='status'].hidden")
  end

  it "shows results when previewing the result state" do
    render_inline(described_class.new(preview_state: :result))

    expect(page).to have_css("[data-testid='spot-result']", count: 2)
    expect(page).to have_no_css("[data-spot-target='resultList'].hidden")
    expect(page).to have_css("[data-spot-target='resultName']", text: "PILOT 18")
  end

  it "shows the empty state when previewing empty" do
    render_inline(described_class.new(preview_state: :empty))

    expect(page).to have_css("[data-testid='spot-empty']")
    expect(page).to have_no_css("[data-spot-target='empty'].hidden")
  end

  it "shows the error state when previewing error" do
    render_inline(described_class.new(preview_state: :error))

    expect(page).to have_css("[data-testid='spot-error']")
    expect(page).to have_no_css("[data-spot-target='error'].hidden")
  end
end
