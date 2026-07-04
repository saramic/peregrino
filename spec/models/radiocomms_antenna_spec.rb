require "rails_helper"

RSpec.describe RadiocommsAntenna, type: :model do
  describe "#radiocomms_devices" do
    it "finds devices by the shared ACMA antenna id" do
      antenna = RadiocommsAntenna.create!(acma_antenna_id: 81_209, antenna_type: "Yagi")
      device = RadiocommsDevice.create!(acma_sdd_id: 1, acma_antenna_id: 81_209)

      expect(antenna.radiocomms_devices).to contain_exactly(device)
    end
  end
end
