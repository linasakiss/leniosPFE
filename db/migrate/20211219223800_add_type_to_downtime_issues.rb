class AddTypeToDowntimeIssues < ActiveRecord::Migration[5.2]
  def change
    add_column :downtime_issues, :oee_type, :integer, default: 0
    add_index :machines, :name, unique: true
  end
end
