class AddTotalSellPriceToDemandLineItems < ActiveRecord::Migration[6.1]
  def up
    add_column :demand_line_items, :total_sell_price, :float, default: 0.0
    migrate_old_demand_line_items
  end

  def down
    remove_column :demand_line_items, :total_sell_price
  end

  private

  def migrate_old_demand_line_items
    DemandLineItem.all.each do |demand_line_item|
      demand_line_item.update_column(:total_sell_price, demand_line_item.quantity * demand_line_item.unit_sell_price) if !demand_line_item.unit_sell_price&.blank? && demand_line_item.unit_sell_price&.positive? && demand_line_item.quantity&.positive?
    end
  end
end
