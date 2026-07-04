# frozen_string_literal: true

class RadiocommsLicence < ApplicationRecord
  belongs_to :client, class_name: "RadiocommsClient",
    foreign_key: :acma_client_no, primary_key: :acma_client_no, optional: true, inverse_of: :radiocomms_licences
  has_many :radiocomms_devices,
    foreign_key: :licence_no, primary_key: :licence_no, inverse_of: :licence

  def service_name = RadiocommsDevice::SERVICE_NAMES[sv_id]
end
