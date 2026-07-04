# frozen_string_literal: true

class SyncAcmaJob < ApplicationJob
  queue_as :default

  def perform
    SpotterAdapters::AcmaImporter.call
  end
end
