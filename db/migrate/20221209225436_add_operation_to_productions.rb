class AddOperationToProductions < ActiveRecord::Migration[5.2]
  def up
    remove_column :productions, :operation_id if column_exists? :productions, :operation_id
    add_reference :productions, :operation, foreign_key: true
    add_column :productions, :total_duration, :float, default: 0.0
  end

  def down
    remove_column :productions, :operation_id
    remove_column :productions, :total_duration
  end
end
