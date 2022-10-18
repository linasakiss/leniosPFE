class AddCustomPropertiesToOrders < ActiveRecord::Migration[5.2]
  def change
    add_column :orders, :custom_properties, :jsonb, null: false, default: {}, index: { using: :gin }
  end
end
