class AddPrinterToMachines < ActiveRecord::Migration[6.1]
  def change
    add_reference :machines, :printer, null: true, foreign_key: true
  end
end
