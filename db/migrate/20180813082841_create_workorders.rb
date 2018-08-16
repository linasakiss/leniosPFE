class CreateWorkorders < ActiveRecord::Migration[5.2]
  def change
    create_table :workorders do |t|
      t.references :company, foreign_key: true
      t.references :order, foreign_key: true
      t.references :product, foreign_key: true
      t.float :quantity
      t.integer :number

      t.timestamps
    end
  end
end
