class AddOeeFieldsToProductions < ActiveRecord::Migration[5.2]
  def change
    add_column :productions, :performance, :float
    add_column :productions, :quality, :float

    Production.find_each(&:save)
  end

  def down
    remove_column :productions, :performance, :float
    remove_column :productions, :quality, :float
  end
end
