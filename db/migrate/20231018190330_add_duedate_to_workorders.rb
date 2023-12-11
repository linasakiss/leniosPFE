class AddDuedateToWorkorders < ActiveRecord::Migration[6.1]
  def change
    add_column :workorders, :duedate, :datetime
  end
end
