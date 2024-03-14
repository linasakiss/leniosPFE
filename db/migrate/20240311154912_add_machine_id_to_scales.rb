class AddMachineIdToScales < ActiveRecord::Migration[6.1]
  def change
    add_column :scales, :machine_id, :bigint
    add_index :scales, :machine_id
  end
end
