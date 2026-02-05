class AddSettingsToOperations < ActiveRecord::Migration[6.1]
  def change
    add_column :operations, :settings, :jsonb, default: []
  end
end
