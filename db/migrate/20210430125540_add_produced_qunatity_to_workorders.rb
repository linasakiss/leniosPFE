class AddProducedQunatityToWorkorders < ActiveRecord::Migration[5.2]
  def change
    add_column :workorders, :produced_quantity, :float, default: 0.0
  end
end
