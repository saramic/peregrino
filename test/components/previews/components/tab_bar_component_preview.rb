class Components::TabBarComponentPreview < Lookbook::Preview
  layout "component_preview"

  # Overview tab active — the default landing spot once a journey starts
  def overview_active
    render TabBarComponent.new(active: :overview)
  end

  # Waypoints tab active
  def waypoints_active
    render TabBarComponent.new(active: :call_history)
  end

  # Queue tab active
  def queue_active
    render TabBarComponent.new(active: :queue)
  end

  # Landing page — visible for layout consistency, but not yet navigable
  def disabled
    render TabBarComponent.new(enabled: false)
  end
end
