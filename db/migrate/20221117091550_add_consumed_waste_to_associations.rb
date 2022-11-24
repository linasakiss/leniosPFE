class AddConsumedWasteToAssociations < ActiveRecord::Migration[6.1]
  def change
    add_column :associations, :non_conformity_consumable, :bool, default: false
    add_column :workorders, :name, :string
    add_column :workorders, :reference, :string
  end
end
