class AddSortToMachines < ActiveRecord::Migration[5.2]
  def change
    add_column :machines, :sort, :integer
  end
end
