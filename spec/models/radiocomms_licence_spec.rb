require "rails_helper"

RSpec.describe RadiocommsLicence, type: :model do
  describe "#client" do
    it "finds the client by the shared ACMA client number" do
      client = RadiocommsClient.create!(acma_client_no: 102, licencee: "Bruce Abrahams")
      licence = RadiocommsLicence.create!(licence_no: "100000/1", acma_client_no: 102)

      expect(licence.client).to eq(client)
    end

    it "is nil when no matching client was imported" do
      licence = RadiocommsLicence.create!(licence_no: "100000/1", acma_client_no: 999)

      expect(licence.client).to be_nil
    end
  end

  describe "#service_name" do
    it "resolves the SV_ID against the known service names" do
      licence = RadiocommsLicence.create!(licence_no: "100000/1", sv_id: 3)

      expect(licence.service_name).to eq("Land Mobile")
    end

    it "is nil for an unrecognised SV_ID" do
      licence = RadiocommsLicence.create!(licence_no: "100000/1", sv_id: 999_999)

      expect(licence.service_name).to be_nil
    end
  end
end
