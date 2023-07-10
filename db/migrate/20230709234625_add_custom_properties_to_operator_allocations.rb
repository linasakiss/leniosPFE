class AddCustomPropertiesToOperatorAllocations < ActiveRecord::Migration[6.1]
  def change
    add_column :operator_allocations, :custom_properties, :jsonb, null: false, default: {}, index: { using: :gin }
  end
end
