class CreateRadiocommsSites < ActiveRecord::Migration[8.1]
  def change
    create_table :radiocomms_sites, id: :uuid do |t|
      t.bigint :acma_site_id, null: false
      t.string :name
      t.string :state
      t.string :postcode
      t.float :latitude, null: false
      t.float :longitude, null: false

      t.timestamps
    end
    add_index :radiocomms_sites, :acma_site_id, unique: true
    add_index :radiocomms_sites, [ :latitude, :longitude ]
  end
end
