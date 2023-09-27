class AddCodeToBatches < ActiveRecord::Migration[6.1]
  def change
    add_column :batches, :code, :string
  end
end
