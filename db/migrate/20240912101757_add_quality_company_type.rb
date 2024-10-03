class AddQualityCompanyType < ActiveRecord::Migration[6.1]
  def change
    add_column :company_types, :quality_control, :boolean
  end
end
