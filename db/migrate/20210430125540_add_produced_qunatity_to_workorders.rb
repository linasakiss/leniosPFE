class AddProducedQunatityToWorkorders < ActiveRecord::Migration[5.2]
  def up
    add_column :workorders, :produced_quantity, :float, default: 0.0
    calculate_produced_quantities_for_old_workorders
  end

  def down
    remove_column :workorders, :produced_quantity
  end

  private

  def calculate_produced_quantities_for_old_workorders
    Workorder.all.each do |wo|
      wo.productions.first&.calculate_produced_quantity
    end
  end
end
