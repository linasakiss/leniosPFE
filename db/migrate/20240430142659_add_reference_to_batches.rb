class AddReferenceToBatches < ActiveRecord::Migration[6.1]
  def change
    add_column :batches, :reference, :string, unique: true, where: "reference IS NOT NULL AND reference != ''"
  end
end
