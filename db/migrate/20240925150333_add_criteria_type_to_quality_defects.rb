class AddCriteriaTypeToQualityDefects < ActiveRecord::Migration[6.1]
  def change
    add_column :quality_defects, :criteria_type, :integer
  end
end
