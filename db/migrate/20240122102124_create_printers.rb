class CreatePrinters < ActiveRecord::Migration[6.1]
  def change
    create_table :printers do |t|
      t.string :name
      t.uuid :uuid, default: 'uuid_generate_v4()', null: false, index: true

      t.timestamps
    end
  end
end
