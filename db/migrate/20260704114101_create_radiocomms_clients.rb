class CreateRadiocommsClients < ActiveRecord::Migration[8.1]
  def change
    create_table :radiocomms_clients, id: :uuid do |t|
      t.bigint :acma_client_no, null: false
      t.string :licencee
      t.string :trading_name

      t.timestamps
    end
    add_index :radiocomms_clients, :acma_client_no, unique: true
  end
end
