class AddParentIdToWarehouses < ActiveRecord::Migration[6.1]
  def change
    add_column :warehouses, :parent_id, :bigint
    add_column :warehouses, :code, :string

    add_index :warehouses, :parent_id
    add_index :warehouses, :code
  end
end
