class AddImageStockSourceToBatches < ActiveRecord::Migration[6.1]
  def change
    add_column :batches, :image_stock_source, :boolean, default: false, null: true
  end
end
