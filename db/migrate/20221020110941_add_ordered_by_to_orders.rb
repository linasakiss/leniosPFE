class AddOrderedByToOrders < ActiveRecord::Migration[5.2]
  def change
    add_reference :orders, :ordered_by, polymorphic: true
  end
end
