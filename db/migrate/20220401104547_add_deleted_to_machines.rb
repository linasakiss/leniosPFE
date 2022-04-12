class AddDeletedToMachines < ActiveRecord::Migration[5.2]
  def change
    add_column :machines, :deleted, :boolean, default: false
  end
end
