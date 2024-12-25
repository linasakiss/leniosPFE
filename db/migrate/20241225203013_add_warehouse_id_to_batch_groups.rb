class AddWarehouseIdToBatchGroups < ActiveRecord::Migration[6.1]
  def change
    add_reference :batch_groups, :warehouse, foreign_key: true, null: true
  end
end
