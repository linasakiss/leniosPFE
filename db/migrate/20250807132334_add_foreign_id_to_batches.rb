class AddForeignIdToBatches < ActiveRecord::Migration[6.1]
  def change
    add_column :batches, :foreign_id, :string
  end
end
