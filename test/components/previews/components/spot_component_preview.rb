class Components::SpotComponentPreview < Lookbook::Preview
  layout "component_preview"

  # Tab only — shelf closed
  def default
    render SpotComponent.new
  end

  # Shelf open, ready for the traveller to tap "What's that?"
  def open
    render SpotComponent.new(preview_state: :open)
  end

  # Looking up the nearest ship, aircraft or antenna
  def loading
    render SpotComponent.new(preview_state: :loading)
  end

  # A candidate was found and narrated
  def result
    render SpotComponent.new(preview_state: :result)
  end

  # Nothing identifiable within range
  def empty
    render SpotComponent.new(preview_state: :empty)
  end

  # The lookup service couldn't be reached
  def error
    render SpotComponent.new(preview_state: :error)
  end
end
