# frozen_string_literal: true

module SpotHelpers
  def stub_spot(kind:, summary:, distance_m: 500, **fields)
    allow(SpotterService).to receive(:call).and_return({ kind:, distance_m:, summary:, **fields })
  end

  def stub_spot_unavailable
    allow(SpotterService).to receive(:call).and_return(nil)
  end
end

RSpec.configure do |config|
  config.include SpotHelpers, type: :feature
end
