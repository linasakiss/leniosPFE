class AddStockedToOrders < ActiveRecord::Migration[6.1]
  def change
    add_column :portal_orders, :data, :jsonb, null: false, default: {}, index: { using: :gin }
  end
end
