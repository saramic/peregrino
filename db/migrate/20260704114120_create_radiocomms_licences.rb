class CreateRadiocommsLicences < ActiveRecord::Migration[8.1]
  def change
    create_table :radiocomms_licences, id: :uuid do |t|
      t.string :licence_no, null: false
      t.bigint :acma_client_no
      t.integer :sv_id
      t.string :licence_type_name
      t.string :licence_category_name
      t.string :status_text
      t.date :date_issued
      t.date :date_of_expiry
      t.string :ship_name

      t.timestamps
    end
    add_index :radiocomms_licences, :licence_no, unique: true
  end
end
