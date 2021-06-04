class AddEstimatedFinishDatetimeToWorkorders < ActiveRecord::Migration[5.2]
  def change
    add_column :workorders, :estimated_finish_datetime, :datetime
    add_column :workorders, :planned_finish_datetime, :datetime
    add_column :workorders, :planned_start_datetime, :datetime
  end
end
