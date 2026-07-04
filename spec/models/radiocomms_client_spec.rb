require "rails_helper"

RSpec.describe RadiocommsClient, type: :model do
  describe "#radiocomms_licences" do
    it "finds licences by the shared ACMA client number" do
      client = RadiocommsClient.create!(acma_client_no: 102, licencee: "Bruce Abrahams")
      licence = RadiocommsLicence.create!(licence_no: "100000/1", acma_client_no: 102)

      expect(client.radiocomms_licences).to contain_exactly(licence)
    end
  end
end
