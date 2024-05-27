class AddOrderToAssociations < ActiveRecord::Migration[6.1]
  def change
    add_column :associations, :order, :integer
  end
end
