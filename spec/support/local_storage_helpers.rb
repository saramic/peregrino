# frozen_string_literal: true

RSpec.configure do |config|
  # localStorage persists for the whole browser session, not per example —
  # interest selections, output-mode, and snippet-mode would otherwise leak
  # from one :js example into the next. Same class of issue as IndexedDB
  # (see playback_store_helpers.rb), but localStorage.clear() has no
  # cross-connection blocking semantics, so a plain synchronous call works.
  config.after(:each, :js) do
    page.execute_script("window.localStorage.clear()")
  rescue StandardError
    nil
  end
end
