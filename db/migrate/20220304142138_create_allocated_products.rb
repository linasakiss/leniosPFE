class CreateAllocatedProducts < ActiveRecord::Migration[5.2]
  def change
    create_table :allocated_products do |t|
      t.references :product, foreign_key: true
      t.references :workorder, foreign_key: true
      t.references :association, foreign_key: true
      t.references :batch, foreign_key: true
      t.float :quantity, default: 0.0

      t.timestamps
    end
  end
end
