class CreateBatchGroups < ActiveRecord::Migration[6.1]
  def change
    create_table :batch_groups do |t|
      t.uuid :uuid
      t.string :number
      t.float :quantity
      t.float :locked_quantity
      t.references :supplier
      t.datetime :expiration_date
      t.datetime :production_date
      t.references :product
      t.jsonb :details
      t.references :packaging
      t.references :batch

      t.timestamps
    end
  end
end
