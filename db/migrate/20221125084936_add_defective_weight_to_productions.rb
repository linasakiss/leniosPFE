class AddDefectiveWeightToProductions < ActiveRecord::Migration[6.1]
  def change
    add_column :productions, :defective_weight, :float, default: 0.0
  end
end
