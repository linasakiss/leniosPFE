class AddDefectiveQuantityToSubProductions < ActiveRecord::Migration[6.1]
  def change
    add_column :sub_productions, :defective_quantity, :float, default: 0
    add_reference :sub_productions, :workorder, null: true, foreign_key: true
  end
end
