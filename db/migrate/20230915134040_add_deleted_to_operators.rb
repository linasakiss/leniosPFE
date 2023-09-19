class AddDeletedToOperators < ActiveRecord::Migration[6.1]
  def change
    add_column :operators, :deleted, :boolean, default: false
  end
end
