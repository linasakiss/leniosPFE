class AddMachineIdToDowntimeIssueConfigs < ActiveRecord::Migration[6.1]
  def change
    add_column :downtime_issue_configs, :machine_id, :integer
    add_index :downtime_issue_configs, :machine_id
  end
end
