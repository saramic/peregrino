# frozen_string_literal: true

# The logo/falcon scene, tagline, output toggle, Interests/Spot shelf tabs,
# and the Start-button-or-audio-controls block — shared verbatim across the
# landing page and all three journey pages (Overview/Call History/Queue),
# via journey_controller.js which is attached wherever this renders.
class JourneyHeaderComponent < ViewComponent::Base
  def initialize(journey_started: false, paused: false)
    @journey_started = journey_started
    @paused = paused
  end

  private

  def journey_started?      = @journey_started
  def start_controls_hidden? = journey_started?
  def audio_controls_hidden? = !journey_started?

  def paused?            = @paused
  def pause_label        = paused? ? "Resume" : "Pause"
  def pause_icon_hidden? = paused?
  def play_icon_hidden?  = !paused?
end
