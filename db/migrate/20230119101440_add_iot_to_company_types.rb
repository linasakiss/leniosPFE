class AddIotToCompanyTypes < ActiveRecord::Migration[6.1]
  def change
    add_column :company_types, :iot, :boolean, default: false
  end
end
