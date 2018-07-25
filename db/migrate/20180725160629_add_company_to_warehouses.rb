class AddCompanyToWarehouses < ActiveRecord::Migration[5.0]
  def change
    add_reference :warehouses, :company, foreign_key: true
  end
end
