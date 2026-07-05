# frozen_string_literal: true

RSpec.configure do |config|
  # IndexedDB is real browser storage — unlike the SQL database it isn't
  # rolled back by use_transactional_fixtures, so queued items would
  # otherwise leak from one :js example into the next inside the same
  # browser session. Names must match indexed_db_store.js.
  #
  # Clear-and-close rather than deleteDatabase: IndexedDBPlaybackStore keeps
  # its connection open for the page's lifetime and never closes it, so a
  # delete issued from this same still-open page would block on that
  # connection and race the next example's page load. A plain readwrite
  # transaction has no such blocking semantics, and closing the handle here
  # guarantees nothing is left open when the next page loads.
  config.after(:each, :js) do
    page.evaluate_async_script(<<~JS)
      var callback = arguments[arguments.length - 1]
      var req = indexedDB.open('peregrino-playback')
      req.onerror = callback
      req.onsuccess = function () {
        var db = req.result
        if (!db.objectStoreNames.contains('items')) {
          db.close()
          callback()
          return
        }
        var tx = db.transaction('items', 'readwrite')
        tx.objectStore('items').clear()
        tx.oncomplete = function () { db.close(); callback() }
        tx.onerror = function () { db.close(); callback() }
      }
    JS
  rescue StandardError
    nil
  end
end
