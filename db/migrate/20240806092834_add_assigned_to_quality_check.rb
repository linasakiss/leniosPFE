class AddAssignedToQualityCheck < ActiveRecord::Migration[6.1]
  def change
    add_column :quality_checks, :assigned, :boolean, default: false
  end
end
