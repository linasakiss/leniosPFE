class AddUniqueIndexToOperationAssociations < ActiveRecord::Migration[6.1]
  def change
    add_index :operation_associations, %i[operation_id product_id], unique: true
  end
end
