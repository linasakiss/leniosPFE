class AddCustomPropertiesToBatches < ActiveRecord::Migration[6.1]
  def change
    add_column :batches, :custom_properties, :jsonb, default: {}, null: false
  end
end
