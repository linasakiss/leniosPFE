class AddProductionWasteTitlesToCompanies < ActiveRecord::Migration[6.1]
  def change
    add_column :companies, :production_waste_titles, :jsonb, null: false, default: '{}'
  end
end
