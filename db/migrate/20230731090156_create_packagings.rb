class CreatePackagings < ActiveRecord::Migration[6.1]
  def change
    create_table :packagings do |t|
      t.integer :product_id
      t.string :name
      t.string :packaging_type
      t.jsonb :properties
      t.float :quantity

      t.timestamps
    end
    add_column :packagings, :product_id, :integer
  end
end
