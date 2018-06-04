class CreatePrices < ActiveRecord::Migration[5.0]
  def change
    create_table :prices do |t|
      t.references :product, foreign_key: true
      t.float :buy_price
      t.float :sell_price
      t.boolean :archived, default: false

      t.timestamps
    end
  end
end
