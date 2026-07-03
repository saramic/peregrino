class Components::DevLocationPickerComponentPreview < Lookbook::Preview
  layout "component_preview"

  # Badge only — no override set
  def default
    render DevLocationPickerComponent.new
  end

  # Override active — banner and active indicator visible
  def override_active
    render DevLocationPickerComponent.new(preview_state: :override_active)
  end

  # Shelf open with map — click the map to pick a location
  def shelf_open
    render DevLocationPickerComponent.new(preview_state: :shelf_open)
  end
end
