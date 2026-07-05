# frozen_string_literal: true

require "rails_helper"

RSpec.describe QueueComponent, type: :component do
  it "renders the placeholder" do
    render_inline(described_class.new)

    expect(page).to have_css("[data-testid='queue-placeholder']")
  end
end
