class AddIndexToOperationsMachinesReference < ActiveRecord::Migration[6.1]
  def change
    add_index :operations_machines, :reference, unique: true, where: "(reference <> '')"
  end
end
