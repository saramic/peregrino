# frozen_string_literal: true

# The tab bar shown below JourneyHeaderComponent on every page — Overview /
# History / Queue, each a real route (Turbo intercepts the links
# automatically since it's already loaded app-wide). On the landing page,
# rendered with enabled: false — visible for layout consistency, but not
# yet navigable since there's no journey to tab between.
class TabBarComponent < ViewComponent::Base
  TABS = [
    { key: :overview, label: "Overview", path: "/journey/overview" },
    { key: :call_history, label: "Waypoints", path: "/journey/call_history" },
    { key: :queue, label: "Queue", path: "/journey/queue" }
  ].freeze

  def initialize(active: nil, enabled: true)
    @active = active&.to_sym
    @enabled = enabled
  end

  private

  def enabled? = @enabled

  def tabs
    TABS.map { |tab| tab.merge(active: enabled? && tab[:key] == @active) }
  end
end
