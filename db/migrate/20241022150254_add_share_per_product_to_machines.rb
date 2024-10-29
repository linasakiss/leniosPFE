class AddSharePerProductToMachines < ActiveRecord::Migration[6.1]
  def change
    add_column :machines, :share_per_product, :float
  end
end
