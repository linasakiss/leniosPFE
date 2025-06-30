class AddUniqueIndexToBatchesReference < ActiveRecord::Migration[6.1]
  def change
    add_index :batches, :reference, unique: true, where: "(reference <> '')"
  end
end
