class AddConnectionWarehouseToIntegrations < ActiveRecord::Migration[6.1]
  def change
    add_column :integrations, :connection_warehouse, :jsonb
  end
end
