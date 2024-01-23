class AddPrintedByToPrinters < ActiveRecord::Migration[6.1]
  def change
    add_reference :printers, :printed_by, polymorphic: true, index: true
  end
end
