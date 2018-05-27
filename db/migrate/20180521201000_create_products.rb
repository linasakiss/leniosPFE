class CreateProducts < ActiveRecord::Migration[5.0]
  def change
    create_table :products do |t|
      t.string :name
      t.integer :quantity, default: 0
      t.string :tag_name
      t.boolean :is_component
      t.boolean :is_final_product
      t.timestamps
    end
  end
end
