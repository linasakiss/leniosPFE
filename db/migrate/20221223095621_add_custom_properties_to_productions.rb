class AddCustomPropertiesToProductions < ActiveRecord::Migration[6.1]
  def change
    add_column :productions, :custom_properties, :jsonb, null: false, default: {}, index: { using: :gin }
  end
end
