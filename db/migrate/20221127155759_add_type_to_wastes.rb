class AddTypeToWastes < ActiveRecord::Migration[6.1]
  def change
    add_column :wastes, :waste_type, :integer, default: 0
    # Ex:- :default =>''
    add_column :associations, :global_waste_consumable, :bool
    add_column :productions, :global_waste, :float, default: 0.0
  end
end
