class CreateRadiocommsAntennas < ActiveRecord::Migration[8.1]
  def change
    create_table :radiocomms_antennas, id: :uuid do |t|
      t.bigint :acma_antenna_id, null: false
      t.string :antenna_type
      t.string :model
      t.string :manufacturer
      t.float :gain
      t.float :antenna_size
      t.float :band_min_freq
      t.string :band_min_freq_unit
      t.float :band_max_freq
      t.string :band_max_freq_unit

      t.timestamps
    end
    add_index :radiocomms_antennas, :acma_antenna_id, unique: true
  end
end
