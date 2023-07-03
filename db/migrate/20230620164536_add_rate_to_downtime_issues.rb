class AddRateToDowntimeIssues < ActiveRecord::Migration[6.1]
  def up
    add_column :downtime_issues, :rate, :float
    migrate_old_downtimes_issue
  end

  def down
    remove_column :downtime_issues, :rate, :float
  end

  def migrate_old_downtimes_issue
    DowntimeIssue.where(oee_type: 'affecting_availability', rate: nil).update_all(rate: 100)
    DowntimeIssue.where(oee_type: 'affecting_performance', rate: nil).update_all(rate: 0)
  end
end
