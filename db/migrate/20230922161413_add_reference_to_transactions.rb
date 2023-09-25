class AddReferenceToTransactions < ActiveRecord::Migration[6.1]
  def change
    add_column :transactions, :reference, :string
    add_index :transactions, :reference, unique: true, where: "(reference <> '')"
  end
end
