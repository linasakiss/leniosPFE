class AddUnitPriceToBatches < ActiveRecord::Migration[6.1]
  def change
    add_column :batches, :unit_price, :float
  end
end
