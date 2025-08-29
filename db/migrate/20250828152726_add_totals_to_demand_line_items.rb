class AddTotalsToDemandLineItems < ActiveRecord::Migration[6.1]
  def change
    add_column :demand_line_items, :estimated_min, :float
    add_column :demand_line_items, :estimated_max, :float
    add_column :demand_line_items, :remaining_min, :float
    add_column :demand_line_items, :remaining_max, :float
  end
end
