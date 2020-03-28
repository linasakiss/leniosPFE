class AddSupplyToCompanyTypes < ActiveRecord::Migration[5.2]
  def change
    add_column :company_types, :supply, :boolean, default: true
    add_column :company_types, :portals, :boolean, default: false
  end
end
