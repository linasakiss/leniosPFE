class AddSettingsToCompanies < ActiveRecord::Migration[5.2]
  def change
    add_column :companies, :settings, :jsonb, null: false, default: '{}'
  end
end
