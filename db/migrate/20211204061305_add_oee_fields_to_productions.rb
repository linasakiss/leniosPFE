class AddOeeFieldsToProductions < ActiveRecord::Migration[5.2]
  def change
    add_column :productions, :performance, :float
    add_column :productions, :quality, :float

    Production.last(1000).find_all(&:save)
  end

  def down
    remove_column :productions, :performance, :float
    remove_column :productions, :quality, :float
  end
end
