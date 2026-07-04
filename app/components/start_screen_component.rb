# frozen_string_literal: true

class StartScreenComponent < ViewComponent::Base
  STATES = %i[initial locating located proposed narrating paused].freeze

  def initialize(preview_state: :initial, location_detail: nil, topic_detail: nil)
    @preview_state   = preview_state.to_sym
    @location_detail = location_detail || default_location_detail
    @topic_detail    = topic_detail    || default_topic_detail
  end

  # Steps list
  def steps_hidden?          = @preview_state == :initial

  # CTA / audio controls
  def start_controls_hidden? = %i[narrating paused].include?(@preview_state)
  def audio_controls_hidden? = !start_controls_hidden?

  # Location & Topic — combined into one step, so the icon reflects the
  # whole location-then-locality resolution, not just GPS/IP resolving.
  def location_status
    case @preview_state
    when :locating, :located                          then "active"
    when :proposed, :narrating, :paused              then "done"
    else                                                   "pending"
    end
  end
  def location_detail_hidden? = !%i[located proposed narrating paused].include?(@preview_state)
  def location_retry_hidden? = !%i[located proposed narrating paused].include?(@preview_state)
  def topic_detail_hidden? = !%i[proposed narrating paused].include?(@preview_state)

  # Pause / Resume button
  def paused?              = @preview_state == :paused
  def pause_label          = paused? ? "Resume" : "Pause"
  def pause_icon_hidden?   = paused?
  def play_icon_hidden?    = !paused?

  private

  def default_location_detail
    %i[located proposed narrating paused].include?(@preview_state) ? "-33.8688, 151.2093  ·  GPS" : nil
  end

  def default_topic_detail
    %i[proposed narrating paused].include?(@preview_state) ? "Sydney" : nil
  end
end
