# frozen_string_literal: true

# The Overview tab's content — the combined Location/Topic step, narrative
# text, and next-topic chips. Reaching /journey/overview implies a journey
# has already started, so there's no "initial" state here — the step list
# is always shown.
class OverviewComponent < ViewComponent::Base
  STATES = %i[locating located proposed narrating paused].freeze

  def initialize(preview_state: :locating, location_detail: nil, topic_detail: nil)
    @preview_state   = preview_state.to_sym
    @location_detail = location_detail || default_location_detail
    @topic_detail    = topic_detail    || default_topic_detail
  end

  # Location & Topic — combined into one step, so the icon reflects the
  # whole location-then-locality resolution, not just GPS/IP resolving.
  def location_status
    case @preview_state
    when :locating, :located             then "active"
    when :proposed, :narrating, :paused  then "done"
    else                                      "pending"
    end
  end
  def location_detail_hidden? = !%i[located proposed narrating paused].include?(@preview_state)
  def location_retry_hidden? = !%i[located proposed narrating paused].include?(@preview_state)
  def topic_detail_hidden? = !%i[proposed narrating paused].include?(@preview_state)

  private

  def default_location_detail
    %i[located proposed narrating paused].include?(@preview_state) ? "-33.8688, 151.2093  ·  GPS" : nil
  end

  def default_topic_detail
    %i[proposed narrating paused].include?(@preview_state) ? "Sydney" : nil
  end
end
