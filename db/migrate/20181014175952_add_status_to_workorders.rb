class AddStatusToWorkorders < ActiveRecord::Migration[5.2]
  def change
    add_column :workorders, :status, :integer, default: 0
    add_reference :workorders, :user, foreign_key: true
    add_reference :workorders, :machine, foreign_key: true
  end
end
