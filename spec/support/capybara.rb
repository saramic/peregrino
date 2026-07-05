# frozen_string_literal: true

require "capybara/rspec"
require "selenium-webdriver"

Capybara.javascript_driver = :selenium_chrome

Capybara.register_driver :selenium_chrome do |app|
  options = Selenium::WebDriver::Chrome::Options.new
  if ENV.fetch("GITHUB_ACTIONS", nil) == "true"
    options.add_argument("--headless")
    options.add_argument("--disable-gpu")
  end
  # Without a pinned size, this machine launches Chrome at a window size
  # that visibly disagrees with what window.innerWidth reports moments
  # later (observed: fixed/right-0 elements laid out ~300px further right
  # than the viewport JS says exists) — intermittently landing a click
  # meant for one SVG wedge on its narrow neighbor instead. Fixing the
  # window size removes that ambiguity outright.
  options.add_argument("--window-size=1440,960")
  options.add_argument("--force-device-scale-factor=1")

  args = { browser: :chrome }
  args[:options] = options if options
  Capybara::Selenium::Driver.new(
    app,
    **args
  )
end
