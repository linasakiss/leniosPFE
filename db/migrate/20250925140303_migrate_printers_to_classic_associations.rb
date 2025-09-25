class MigratePrintersToClassicAssociations < ActiveRecord::Migration[6.1]
  def up
    Printer.where(printed_by_type: 'Machine').find_each do |printer|
      machine = Machine.find_by(id: printer.printed_by_id)
      next unless machine

      machine.update_column(:printer_id, printer.id)
    end

    Printer.where(printed_by_type: 'Warehouse').find_each do |printer|
      warehouse = Warehouse.find_by(id: printer.printed_by_id)
      next unless warehouse

      warehouse.update_column(:printer_id, printer.id)
    end
  end

  def down
    Machine.update_all(printer_id: nil)
    Warehouse.update_all(printer_id: nil)
  end
end
