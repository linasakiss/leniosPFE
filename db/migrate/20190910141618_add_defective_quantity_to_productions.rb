class AddDefectiveQuantityToProductions < ActiveRecord::Migration[5.2]
  def change
    add_column :productions, :defective_quantity, :float, default: 0
  end
end
