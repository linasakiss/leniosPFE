class AddDowntimeIssueIdToDowntimeIssueConfigs < ActiveRecord::Migration[6.1]
  def change
    add_column :downtime_issue_configs, :downtime_issue_id, :integer
    add_index :downtime_issue_configs, :downtime_issue_id
  end
end
