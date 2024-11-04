class ChangeQuantityAndSampleQuantityToFloatInOperationQualityControls < ActiveRecord::Migration[6.1]
  def up
    change_column :operation_quality_controls, :quantity, :float
    change_column :operation_quality_controls, :sample_quantity, :float
  end

  def down
    change_column :operation_quality_controls, :quantity, :integer
    change_column :operation_quality_controls, :sample_quantity, :integer
  end
end
