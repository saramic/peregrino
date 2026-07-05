class Components::InterestPickerComponentPreview < Lookbook::Preview
  layout "component_preview"

  # No interests selected yet
  def default
    render InterestPickerComponent.new
  end

  # A couple selected — border/text highlight visible
  def some_selected
    render InterestPickerComponent.new(selected: %w[N S])
  end

  # At the 3-cap — remaining pills dimmed and unclickable
  def at_cap
    render InterestPickerComponent.new(selected: %w[N I A])
  end
end
