class AddParentDowntimeidtodowntimes < ActiveRecord::Migration[6.1]
  def change
    add_column :downtimes, :parent_downtime_id, :integer
    add_column :downtimes, :child_downtime_id, :integer
  end
end
