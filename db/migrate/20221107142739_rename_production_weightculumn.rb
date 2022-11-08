class RenameProductionWeightculumn < ActiveRecord::Migration[6.1]
  def change
    rename_column :productions, :weight, :total_weight
    add_column :productions, :unit_weight, :float
  end
end
