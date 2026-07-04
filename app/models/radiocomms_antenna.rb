# frozen_string_literal: true

class RadiocommsAntenna < ApplicationRecord
  has_many :radiocomms_devices,
    foreign_key: :acma_antenna_id, primary_key: :acma_antenna_id, inverse_of: :antenna
end
