class AddDataToSubscriptionType < ActiveRecord::Migration[5.2]
  def change
    add_column :subscription_types, :portal, :boolean, default: false
    add_column :subscription_types, :supply, :boolean, default: false
    add_column :subscription_types, :bi, :boolean, default: false
    add_column :subscription_types, :data, :jsonb, null: false, default: {}
  end
end
