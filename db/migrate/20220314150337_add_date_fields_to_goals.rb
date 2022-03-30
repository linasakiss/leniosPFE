class AddDateFieldsToGoals < ActiveRecord::Migration[5.2]
  def change
    add_column :goals, :day, :integer
    add_column :goals, :week, :integer
    add_column :goals, :month, :integer
    add_column :goals, :year, :integer
    add_column :goals, :current_achievement, :float, default: 0

    add_index :goals, :day
    add_index :goals, :week
    add_index :goals, :month
    add_index :goals, :year
  end
end
