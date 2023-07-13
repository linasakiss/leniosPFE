class AddSettingsToAreas < ActiveRecord::Migration[6.1]
  def change
    add_column :areas, :settings, :jsonb
  end
end
