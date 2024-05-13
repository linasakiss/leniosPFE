class CreateOperationQualityControls < ActiveRecord::Migration[6.1]
  def change
    create_table :operation_quality_controls do |t|
      t.integer :type
      t.float :v_min
      t.float :v_max
      t.boolean :control_value
      t.string :frequency_type
      t.float :duration
      t.float :quantity
      t.float :sample_quantity
      t.string :unit
      t.references :operation, foreign_key: true
      t.references :quality_defect, foreign_key: true

      t.timestamps
    end
  end
end
