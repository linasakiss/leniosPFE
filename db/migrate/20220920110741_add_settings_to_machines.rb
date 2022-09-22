class AddSettingsToMachines < ActiveRecord::Migration[5.2]
  def change
    add_column :machines, :settings, :jsonb, null: false, default: '{}'
    rename_column :machines, :ot_counter_active, :connected
  end
end
