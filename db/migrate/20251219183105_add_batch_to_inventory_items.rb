class AddBatchToInventoryItems < ActiveRecord::Migration[6.1]
  def change
    add_reference :inventory_items, :batch, foreign_key: true
  end
end
