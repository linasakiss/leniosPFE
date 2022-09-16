class AddDataToOrders < ActiveRecord::Migration[5.2]
  def change
    add_column :orders, :data, :jsonb, null: false, default: {}
    add_column :demand_line_items, :data, :jsonb, null: false, default: {}
    add_column :workorders, :demand_line_item_id, :bigint
    add_reference :prices, :source, polymorphic: true, index: true
  end
end
