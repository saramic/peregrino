require "rails_helper"

RSpec.describe RadiocommsDevice, type: :model do
  describe "#site" do
    it "finds the site by the shared ACMA site id" do
      site = RadiocommsSite.create!(acma_site_id: 1, name: "Fort Hill Wharf", latitude: -12.47, longitude: 130.85)
      device = RadiocommsDevice.create!(acma_sdd_id: 1, acma_site_id: 1)

      expect(device.site).to eq(site)
    end
  end

  describe "#antenna" do
    it "finds the antenna by the shared ACMA antenna id" do
      antenna = RadiocommsAntenna.create!(acma_antenna_id: 81_209, antenna_type: "Yagi")
      device = RadiocommsDevice.create!(acma_sdd_id: 1, acma_antenna_id: 81_209)

      expect(device.antenna).to eq(antenna)
    end
  end

  describe "#licence" do
    it "finds the licence by the shared licence number" do
      licence = RadiocommsLicence.create!(licence_no: "9469862")
      device = RadiocommsDevice.create!(acma_sdd_id: 1, licence_no: "9469862")

      expect(device.licence).to eq(licence)
    end
  end

  describe "#service_name" do
    it "resolves the SV_ID against the known service names" do
      device = RadiocommsDevice.create!(acma_sdd_id: 1, sv_id: 85)

      expect(device.service_name).to eq("Spectrum")
    end
  end
end
