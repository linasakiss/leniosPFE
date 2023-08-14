class AddReferenceToOperationsMachines < ActiveRecord::Migration[6.1]
  def change
    add_column :operations_machines, :reference, :string
  end
end
