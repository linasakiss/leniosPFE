class AddCustomPropertiesToOperationsMachines < ActiveRecord::Migration[6.1]
  def change
    add_column :operations_machines, :custom_properties, :jsonb, null: false, default: {}, index: { using: :gin }
  end
end
