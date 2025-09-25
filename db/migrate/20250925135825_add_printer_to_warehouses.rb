class AddPrinterToWarehouses < ActiveRecord::Migration[6.1]
  def change
    add_reference :warehouses, :printer, null: true, foreign_key: true
  end
end
