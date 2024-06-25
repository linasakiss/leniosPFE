class AddIterationIdToAllocatedProducts < ActiveRecord::Migration[6.1]
  def change
    add_reference :allocated_products, :iteration, null: true, foreign_key: true
    add_column :workorders, :current_iteration_id, :integer
  end
end
