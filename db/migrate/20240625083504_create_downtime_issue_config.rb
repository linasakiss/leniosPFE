class CreateDowntimeIssueConfig < ActiveRecord::Migration[6.1]
  def change
    create_table :downtime_issue_configs do |t|
      t.integer :machine_id
      t.float :duration
      t.timestamps
    end
  end
end
