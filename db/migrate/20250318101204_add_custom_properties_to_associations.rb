class AddCustomPropertiesToAssociations < ActiveRecord::Migration[6.1]
  def change
    add_column :associations, :custom_properties, :jsonb, default: {}, null: false
  end
end
