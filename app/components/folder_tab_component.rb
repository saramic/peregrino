# frozen_string_literal: true

# A manila-folder-style divider tab, fixed to the right edge of the screen.
# Tabs stack top-to-bottom by `index` so additional tabs just take the next
# index and line up automatically, like a real set of folder dividers.
class FolderTabComponent < ViewComponent::Base
  renders_one :icon

  # The main screen's content is vertically *centered*, not top-anchored, so
  # on short viewports it can shift up into a tab sitting at the literal top
  # edge. A small clearance here keeps tabs visually "at the top" without
  # colliding with the title/tagline.
  TOP_OFFSET_REM = 4.5
  TAB_HEIGHT_REM = 6.0
  TAB_GAP_REM    = 0.75

  def initialize(index:, label:, color:, **attrs)
    @index = index
    @label = label
    @color = color
    @attrs = attrs
  end

  private

  # --dev-banner-offset is set at runtime by dev_location_picker_controller.js
  # when its "override active" banner is showing, so the tabs shift down
  # below it instead of overlapping (defaults to 0px otherwise).
  def style
    "top: calc(#{top_rem}rem + var(--dev-banner-offset, 0px)); background-color: #{@color};"
  end

  def top_rem
    TOP_OFFSET_REM + (@index * (TAB_HEIGHT_REM + TAB_GAP_REM))
  end
end
