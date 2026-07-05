class Components::CallHistoryComponentPreview < Lookbook::Preview
  layout "component_preview"

  # "Waypoints" tab placeholder — for another developer to build out
  def default
    render CallHistoryComponent.new
  end
end
