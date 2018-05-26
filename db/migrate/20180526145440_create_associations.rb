class CreateAssociations < ActiveRecord::Migration[5.0]
  def change
    create_table :associations do |t|
      t.integer :component_id
      t.integer :final_product_id
      t.integer :propotion

      t.timestamps
    end
  end
end
