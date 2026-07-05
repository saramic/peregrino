# frozen_string_literal: true

class InterestPickerComponent < ViewComponent::Base
  INTERESTS = {
    "N" => "Nature",
    "G" => "Engineering",
    "I" => "Science & Discovery",
    "A" => "Art & Design",
    "S" => "People & Culture",
    "T" => "Trailblazers & Rebels",
    "E" => "Industry & Enterprise",
    "C" => "Heritage & Preservation"
  }.freeze

  # Sampled from apaiser's "Colours of Australia" stone swatch chart.
  GHOST_GUM     = "#E7E8E0"
  DAINTREE_HAZE = "#AEAFA9"
  RED_EARTH     = "#B36754"
  SALTBUSH      = "#4A574E"
  BROLGA_GREY   = "#656668"
  MANGROVE      = "#111C28"
  BLUESTONE     = "#3D5A6C"
  DESERT_ROSE   = "#8B5A6B"

  PALETTE = {
    "N" => RED_EARTH,
    "G" => DESERT_ROSE,
    "I" => DAINTREE_HAZE,
    "A" => GHOST_GUM,
    "S" => SALTBUSH,
    "T" => BLUESTONE,
    "E" => BROLGA_GREY,
    "C" => MANGROVE
  }.freeze

  # Labels sit outside the circle (LABEL_RADIUS > RADIUS) so long two-line
  # labels have flat, unconstrained space instead of fighting a tapering
  # wedge for room — LABEL_RADIUS - RADIUS is the clearance band between
  # the circle's edge and the nearest label text.
  RADIUS          = 80
  CENTER          = 200
  LABEL_RADIUS    = 132
  EXPLODE_PX      = 7
  WEDGE_ANGLE_DEG = 360.0 / INTERESTS.size

  def initialize(selected: [])
    @selected = Array(selected)
  end

  private

  def wedges
    INTERESTS.each_key.with_index.map { |code, index| build_wedge(code, index) }
  end

  def build_wedge(code, index)
    start_deg = -90 + (index * WEDGE_ANGLE_DEG)
    mid_deg   = start_deg + (WEDGE_ANGLE_DEG / 2.0)
    end_deg   = start_deg + WEDGE_ANGLE_DEG

    start_point = point_on_circle(RADIUS, start_deg)
    end_point   = point_on_circle(RADIUS, end_deg)
    label_point = point_on_circle(LABEL_RADIUS, mid_deg)
    explode     = point_on_circle(EXPLODE_PX, mid_deg, origin: 0)

    {
      code:        code,
      color:       PALETTE.fetch(code),
      path_d:      "M #{CENTER},#{CENTER} L #{start_point.join(',')} A #{RADIUS},#{RADIUS} 0 0,1 #{end_point.join(',')} Z",
      label_x:     label_point[0],
      label_y:     label_point[1],
      label_rows:  label_rows(INTERESTS.fetch(code)),
      explode_tx:  explode[0],
      explode_ty:  explode[1],
      aria_label:  INTERESTS.fetch(code)
    }
  end

  # Two-word labels ("Art & Design") wrap onto two lines straddling the
  # label point; single-word labels ("Nature") just sit centred on it —
  # each row pairs its text with the tspan dy that positions it.
  def label_rows(label)
    return [ { text: label, dy: "0" } ] unless label.include?(" & ")

    first_word, second_word = label.split(" & ")
    [
      { text: first_word,          dy: "-0.5em" },
      { text: "& #{second_word}",  dy: "1.15em" }
    ]
  end

  def point_on_circle(radius, angle_deg, origin: CENTER)
    radians = angle_deg * Math::PI / 180.0
    [
      (origin + (radius * Math.cos(radians))).round(2),
      (origin + (radius * Math.sin(radians))).round(2)
    ]
  end

  def selected?(code) = @selected.include?(code)

  def disabled?(code) = @selected.size >= 3 && !selected?(code)
end
