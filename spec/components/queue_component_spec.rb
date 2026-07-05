# frozen_string_literal: true

require "rails_helper"

RSpec.describe QueueComponent, type: :component do
  it "renders the trigger tab but keeps the shelf closed by default" do
    render_inline(described_class.new)

    expect(page).to have_css("[data-testid='queue-shelf-trigger']")
    expect(page).to have_css("[data-queue-target='shelf'].translate-x-full")
  end

  it "opens the shelf when previewing the open state" do
    render_inline(described_class.new(preview_state: :open))

    expect(page).to have_css("[data-queue-target='shelf'].translate-x-0")
  end

  it "shows the pending and history preview items" do
    render_inline(described_class.new(preview_state: :open))

    expect(page).to have_css("[data-testid='queue-pending-item']", count: 2)
    expect(page).to have_css("[data-testid='queue-history-item']", count: 1)
    expect(page).to have_css("[data-testid='queue-pending-empty'].hidden", visible: :all)
  end
end
