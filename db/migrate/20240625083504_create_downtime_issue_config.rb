class CreateDowntimeIssueConfig < ActiveRecord::Migration[6.1]
  def change
    create_table :downtime_issue_configs do |t|
      t.integer :machine_id
      t.float :duration
      t.integer :downtime_issue_id
      t.timestamps
    end

    add_index :downtime_issue_configs, :machine_id
    add_index :downtime_issue_configs, :downtime_issue_id
  end
end
