class AddOeeAndOoeToMachines < ActiveRecord::Migration[6.1]
  def change
    add_column :machines, :oee, :float
    add_column :machines, :ooe, :float
  end
end
