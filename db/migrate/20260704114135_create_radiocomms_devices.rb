class CreateRadiocommsDevices < ActiveRecord::Migration[8.1]
  def change
    create_table :radiocomms_devices, id: :uuid do |t|
      t.bigint :acma_sdd_id, null: false
      t.string :licence_no
      t.bigint :acma_site_id
      t.bigint :acma_antenna_id
      t.integer :sv_id
      t.float :frequency
      t.float :bandwidth
      t.float :transmitter_power
      t.string :transmitter_power_unit
      t.float :eirp
      t.string :eirp_unit
      t.float :height
      t.float :azimuth
      t.string :polarisation
      t.string :call_sign
      t.string :station_name
      t.string :device_type

      t.timestamps
    end
    add_index :radiocomms_devices, :acma_sdd_id, unique: true
    add_index :radiocomms_devices, :licence_no
    add_index :radiocomms_devices, :acma_site_id
    add_index :radiocomms_devices, :acma_antenna_id
  end
end
