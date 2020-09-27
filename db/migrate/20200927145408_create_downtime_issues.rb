class CreateDowntimeIssues < ActiveRecord::Migration[5.2]
  def change
    create_table :downtime_issues do |t|
      t.string :name

      t.timestamps
    end
  end
end
