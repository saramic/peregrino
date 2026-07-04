# frozen_string_literal: true

require "rails_helper"

RSpec.describe FolderTabComponent, type: :component do
  it "renders the label and background color" do
    render_inline(described_class.new(index: 0, label: "Interests", color: "#c8952a"))

    expect(page).to have_text("Interests")
    expect(page).to have_css("button[style*='background-color: #c8952a']")
  end

  it "stacks a later index further down the edge" do
    render_inline(described_class.new(index: 0, label: "First", color: "#c8952a"))
    first_top = page.native.at_css("button")["style"]

    render_inline(described_class.new(index: 1, label: "Second", color: "#c8952a"))
    second_top = page.native.at_css("button")["style"]

    expect(first_top).not_to eq(second_top)
  end

  it "renders an icon slot when given" do
    render_inline(described_class.new(index: 0, label: "Interests", color: "#c8952a")) do |c|
      c.with_icon { '<svg data-testid="tab-icon"></svg>'.html_safe }
    end

    expect(page).to have_css("[data-testid='tab-icon']")
  end

  it "renders without an icon" do
    render_inline(described_class.new(index: 0, label: "Plain", color: "#c8952a"))

    expect(page).to have_text("Plain")
  end

  it "passes through arbitrary HTML attributes" do
    render_inline(described_class.new(index: 0, label: "Interests", color: "#c8952a", data: { testid: "my-tab" }))

    expect(page).to have_css("[data-testid='my-tab']")
  end
end
