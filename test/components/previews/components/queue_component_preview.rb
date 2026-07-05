class Components::QueueComponentPreview < Lookbook::Preview
  layout "component_preview"

  # "Queue" tab placeholder — for another developer to build out
  def default
    render QueueComponent.new
  end
end
