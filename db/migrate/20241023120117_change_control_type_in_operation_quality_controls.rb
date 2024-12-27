class ChangeControlTypeInOperationQualityControls < ActiveRecord::Migration[6.0]
  def up
    add_column :operation_quality_controls, :control_type, :integer, array: true, default: []
  end
end
