class CreateBatch < ActiveRecord::Migration[5.2]
  def change
    create_table :batches do |t|
      t.uuid :uuid, default: 'uuid_generate_v4()', null: false, index: true
      t.string :number
      t.float :quantity, default: 0.0
      t.float :locked_quantity, default: 0
      t.references :supplier, foreign_key: true
      t.datetime :expiration_date
      t.datetime :production_date
      t.references :product, foreign_key: true
    end

    add_index :batches, :number, unique: true
  end
end
