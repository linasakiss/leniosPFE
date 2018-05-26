class CreateProducts < ActiveRecord::Migration[5.0]
  def change
    create_table :products do |t|
      t.string :name
      t.integer :quantity
      t.string :tag_name
      t.boolean :is_raw_material
      t.timestamps
    end
  end
end
