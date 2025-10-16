class AddCurrencyToBatches < ActiveRecord::Migration[6.1]
  def change
    add_column :batches, :currency, :string
  end
end
