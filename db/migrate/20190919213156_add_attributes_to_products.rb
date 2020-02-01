class AddAttributesToProducts < ActiveRecord::Migration[5.2]
  def change
    add_column :products, :reference, :string
    add_column :products, :customer_reference, :string
    add_column :products, :code, :string
    add_column :products, :custom_fields, :hstore

    add_index :products, :reference
    add_index :products, :customer_reference
    add_index :products, :code
    add_index :products, :custom_fields
  end
end
