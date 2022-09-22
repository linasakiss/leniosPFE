class AddCustomPropertiesToProducts < ActiveRecord::Migration[5.2]
  def change
    add_column :products, :custom_properties, :jsonb, null: false, default: {}, index: { using: :gin }
  end
end
