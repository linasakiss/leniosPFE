class AddImageStockTimeToBatches < ActiveRecord::Migration[6.1]
  def change
    add_column :batches, :image_stock_time, :datetime
  end
end
