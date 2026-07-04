# frozen_string_literal: true

# "What's that?" shelf — identifies the nearest ship, aircraft or radio
# antenna to the traveller's current position (SpotterService) and narrates
# it. Self-contained like DevLocationPickerComponent: its own controller
# fetches a fresh GPS fix and hits GET journey/spot independently of the
# main journey flow, so all the interactive states below are purely for
# Lookbook previews — the live app always renders :closed and lets
# spot_controller.js drive the rest at runtime.
class SpotComponent < ViewComponent::Base
  STATES = %i[closed open loading result empty error].freeze

  KIND_LABELS = {
    "ship"    => "Ship",
    "plane"   => "Aircraft",
    "antenna" => "Radio antenna"
  }.freeze

  def initialize(preview_state: :closed)
    @preview_state = preview_state.to_sym
  end

  def kinds = KIND_LABELS.keys

  def shelf_open?   = @preview_state != :closed
  def loading?      = @preview_state == :loading
  def result_shown? = @preview_state == :result
  def empty_shown?  = @preview_state == :empty
  def error_shown?  = @preview_state == :error

  def preview_kind_label = KIND_LABELS.fetch("ship")
  def preview_name       = "PILOT 18"
  def preview_distance   = "1.4km away"
  def preview_summary    = "That's a harbour pilot boat, guiding larger ships safely in and out of port."
end
