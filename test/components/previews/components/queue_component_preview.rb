class Components::QueueComponentPreview < Lookbook::Preview
  layout "component_preview"
  # Tab only — shelf closed
  def default
    render QueueComponent.new
  end

  # Shelf open, showing the up-next and history preview items
  def open
    render QueueComponent.new(preview_state: :open)
  end
end
