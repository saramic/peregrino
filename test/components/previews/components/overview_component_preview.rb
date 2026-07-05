class Components::OverviewComponentPreview < Lookbook::Preview
  layout "component_preview"

  # Resolving location — spinner on the location step
  def locating
    render_with_template(locals: { preview_state: :locating })
  end

  # Location found — coordinates shown, topic step spinner active
  def located
    render_with_template(locals: { preview_state: :located })
  end

  # Locality resolved — place name shown, story is being fetched
  def proposed
    render_with_template(locals: { preview_state: :proposed })
  end

  # Narrative fetched, speaking
  def narrating
    render_with_template(locals: { preview_state: :narrating })
  end

  # Speech paused
  def paused
    render_with_template(locals: { preview_state: :paused })
  end
end
