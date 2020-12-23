class CreateDowntimesWorkorders < ActiveRecord::Migration[5.2]
  def change
    create_table :downtimes_workorders do |t|
      t.references :downtime, foreign_key: true
      t.references :workorder, foreign_key: true

      t.timestamps
    end
  end
end
