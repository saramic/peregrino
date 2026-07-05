# frozen_string_literal: true

require "rails_helper"

RSpec.describe CallHistoryComponent, type: :component do
  it "renders the placeholder" do
    render_inline(described_class.new)

    expect(page).to have_css("[data-testid='call-history-placeholder']")
  end
end
