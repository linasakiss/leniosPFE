class AddOperationToAssociations < ActiveRecord::Migration[6.1]
  def change
    add_reference :associations, :operation, null: true, foreign_key: true
  end
end
