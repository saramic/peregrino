# frozen_string_literal: true

namespace :acma do
  desc "Sync the ACMA Register of Radiocommunications Licences data"
  task sync: :environment do
    if SpotterAdapters::AcmaImporter.call
      puts "Synced #{RadiocommsSite.count} sites, #{RadiocommsAntenna.count} antennas, " \
           "#{RadiocommsLicence.count} licences, #{RadiocommsClient.count} clients, " \
           "#{RadiocommsDevice.count} devices"
    else
      abort "ACMA sync failed — see log for details"
    end
  end
end
