class AddSupplierToPrices < ActiveRecord::Migration[6.1]
  def change
    add_reference :prices, :supplier, foreign_key: true, index: true
  end
end
