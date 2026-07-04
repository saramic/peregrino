# frozen_string_literal: true

class SyncAcmaRadiocommsSitesJob < ApplicationJob
  queue_as :default

  def perform
    SpotterAdapters::AcmaSiteImporter.call
  end
end
