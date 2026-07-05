class Components::AboutComponentPreview < Lookbook::Preview
  layout "component_preview"

  # Tab only — shelf closed
  def default
    render AboutComponent.new
  end

  # Shelf open, explaining why Peregrino exists
  def open
    render AboutComponent.new(preview_state: :open)
  end
end
