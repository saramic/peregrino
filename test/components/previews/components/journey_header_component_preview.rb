class Components::JourneyHeaderComponentPreview < Lookbook::Preview
  layout "component_preview"

  # Landing page — Start button showing, no Pause/Restart
  def default
    render_with_template(locals: { journey_started: false, paused: false })
  end

  # Journey under way — Pause/Restart showing, same header as every journey page
  def started
    render_with_template(locals: { journey_started: true, paused: false })
  end

  # Speech paused — Resume button and play icon shown
  def paused
    render_with_template(locals: { journey_started: true, paused: true })
  end
end
