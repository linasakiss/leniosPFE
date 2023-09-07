class AddDeletedToFunctions < ActiveRecord::Migration[6.1]
  def change
    add_column :functions, :deleted, :boolean, default: false
  end
end
