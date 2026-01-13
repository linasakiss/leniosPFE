class AddProcessingToInventories < ActiveRecord::Migration[6.1]
  def change
    add_column :inventories, :processing, :boolean
    add_index  :inventories, :processing
  end
end
