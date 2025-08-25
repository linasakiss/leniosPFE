class AddUniqueIndexToSuppliersReference < ActiveRecord::Migration[6.1]
  def change
    add_index :suppliers, :reference, unique: true
  end
end
