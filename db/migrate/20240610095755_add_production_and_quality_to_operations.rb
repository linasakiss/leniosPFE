class AddProductionAndQualityToOperations < ActiveRecord::Migration[6.1]
  def change
    add_column :operations, :production_operation_id, :integer
    add_column :operations, :production_quality_id, :integer

    add_index :operations, :production_operation_id
    add_index :operations, :production_quality_id

    add_foreign_key :operations, :operations, column: :production_operation_id
    add_foreign_key :operations, :operations, column: :production_quality_id
  end
end
