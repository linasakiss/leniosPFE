class AddDataToPrices < ActiveRecord::Migration[5.2]
  def change
    add_column :prices, :data, :jsonb, null: false, default: '{}'
  end
end
