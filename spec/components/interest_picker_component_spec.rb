# frozen_string_literal: true

require "rails_helper"

RSpec.describe InterestPickerComponent, type: :component do
  it "renders all six interest wedges, unselected by default, in their palette colors" do
    render_inline(described_class.new)

    InterestPickerComponent::INTERESTS.each_key do |code|
      expect(page).to have_css("path[data-interest='#{code}'][fill='#{InterestPickerComponent::PALETTE.fetch(code)}']")
    end
    InterestPickerComponent::INTERESTS.values.each do |label|
      first_line, second_line = label.split(" & ")
      expect(page).to have_css("text", text: first_line)
      expect(page).to have_css("text", text: "& #{second_line}")
    end
    expect(page).to have_css("path[data-interest][data-selected='true']", count: 0)
  end

  it "marks the given interests as selected" do
    render_inline(described_class.new(selected: %w[R S]))

    expect(page).to have_css("path[data-interest='R'][data-selected='true']")
    expect(page).to have_css("path[data-interest='S'][data-selected='true']")
    expect(page).to have_css("path[data-interest='A'][data-selected='false']")
  end

  it "disables the remaining wedges once three are selected" do
    render_inline(described_class.new(selected: %w[R I A]))

    expect(page).to have_css("path[data-interest='S'][data-disabled='true']")
    expect(page).to have_css("path[data-interest='E'][data-disabled='true']")
    expect(page).to have_css("path[data-interest='C'][data-disabled='true']")
    expect(page).to have_css("path[data-interest='R'][data-disabled='false']")
  end
end
