# frozen_string_literal: true

class RadiocommsClient < ApplicationRecord
  has_many :radiocomms_licences,
    foreign_key: :acma_client_no, primary_key: :acma_client_no, inverse_of: :client
end
