class CreateDowntimes < ActiveRecord::Migration[5.2]
  def change
    create_table :downtimes do |t|
      t.references :downtime_issue, foreign_key: true
      t.float :duration
      t.datetime :end_datetime
      t.string :note
      t.boolean :planned, default: false
      t.references :machine, foreign_key: true
      t.references :user, foreign_key: true

      t.timestamps
    end
    add_index :downtimes, :end_datetime
    add_index :downtimes, :planned
  end
end
