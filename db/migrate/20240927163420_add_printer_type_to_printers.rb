class AddPrinterTypeToPrinters < ActiveRecord::Migration[6.1]
  def change
    add_column :printers, :printer_type, :integer, default: 0
    add_column :printers, :printing_attributes, :jsonb, default: '{}', null: false
  end
end
