class AddColumnToCompany < ActiveRecord::Migration[5.2]
  def change
    add_column :companies, :email, :string
    add_column :companies, :phone_number, :integer
    add_column :companies, :address, :string
  end
end
