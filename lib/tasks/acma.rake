# frozen_string_literal: true

namespace :acma do
  desc "Sync the ACMA Register of Radiocommunications Licences site data"
  task sync_sites: :environment do
    if SpotterAdapters::AcmaSiteImporter.call
      puts "Synced #{RadiocommsSite.count} radiocomms sites"
    else
      abort "ACMA site sync failed — see log for details"
    end
  end
end
