class AddFeaturesToCompanies < ActiveRecord::Migration[5.2]
  def change
    add_column :companies, :features, :jsonb, null: false, default: '{}'
  end
end
