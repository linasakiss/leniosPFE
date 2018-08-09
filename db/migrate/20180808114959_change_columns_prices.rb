class ChangeColumnsPrices < ActiveRecord::Migration[5.2]
  def up
    change_table :prices do |t|
      t.change :sell_price, :string
    end
    rename_column :prices, :sell_price, :price_type
    rename_column :prices, :buy_price, :amount
  end

  def down
    change_table :prices do |t|
      t.change :sell_price, :float
    end
    rename_column :prices, :price_type, :sell_price
    rename_column :prices, :amount, :buy_price
  end
end
