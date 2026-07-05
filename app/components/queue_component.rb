# frozen_string_literal: true

# Playback queue shelf — shows what's queued to be spoken next (from the
# "What's that?" shelf) and a history of what's already played this session.
# Self-contained like SpotComponent: its own controller owns IndexedDB-backed
# state and drives everything at runtime; these Ruby-side states only exist
# for Lookbook previews.
class QueueComponent < ViewComponent::Base
  STATES = %i[closed open].freeze

  PREVIEW_PENDING = [
    { kind_label: "Ship", name: "MV HORIZON" },
    { kind_label: "Radio antenna", name: "Castlereagh King MC" }
  ].freeze

  PREVIEW_HISTORY = [
    { kind_label: "Ship", name: "PILOT 18",
      summary: "That's a harbour pilot boat, guiding larger ships safely in and out of port." }
  ].freeze

  def initialize(preview_state: :closed)
    @preview_state = preview_state.to_sym
  end

  def shelf_open? = @preview_state != :closed

  def preview_pending = PREVIEW_PENDING
  def preview_history = PREVIEW_HISTORY
end
