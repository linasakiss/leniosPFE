class AddPrinterIdToBatches < ActiveRecord::Migration[6.1]
  def change
    add_column :batches, :printer_id, :string
  end
end
