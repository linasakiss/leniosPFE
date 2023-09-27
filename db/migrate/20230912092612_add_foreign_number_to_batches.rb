class AddForeignNumberToBatches < ActiveRecord::Migration[6.1]
  def change
    add_column :batches, :foreign_number, :string
    add_index :batches, :foreign_number
  end
end
