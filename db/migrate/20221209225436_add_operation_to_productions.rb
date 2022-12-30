class AddOperationToProductions < ActiveRecord::Migration[5.2]
  def change
    add_reference :productions, :operation, foreign_key: true
    add_column :productions, :total_duration, :float, default: 0.0
  end
end
