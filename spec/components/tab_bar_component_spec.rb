# frozen_string_literal: true

require "rails_helper"

RSpec.describe TabBarComponent, type: :component do
  it "renders all three tabs as links, underlining the active one" do
    render_inline(described_class.new(active: :call_history))

    expect(page).to have_css("a[data-testid='tab-overview'][href='/journey/overview']")
    expect(page).to have_css("a[data-testid='tab-call_history'][aria-current='page']", text: "Waypoints")
    expect(page).to have_css("a[data-testid='tab-queue'][href='/journey/queue']")
    expect(page).to have_no_css("a[data-testid='tab-overview'][aria-current='page']")
  end

  it "renders disabled, non-navigable tabs when enabled is false" do
    render_inline(described_class.new(enabled: false))

    expect(page).to have_no_css("a")
    expect(page).to have_css("span[data-testid='tab-overview']", text: "Overview")
    expect(page).to have_css("span[data-testid='tab-queue']", text: "Queue")
  end
end
