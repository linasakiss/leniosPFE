class AddQualityCompanyType < ActiveRecord::Migration[6.1]
  def up
    return if column_exists?(:company_types, :quality_control)

    add_column :company_types, :quality_control, :boolean
  end

  def down
    return unless column_exists?(:company_types, :quality_control)

    remove_column :company_types, :quality_control
  end
end
