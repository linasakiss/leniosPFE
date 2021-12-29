class CreateGoals < ActiveRecord::Migration[5.2]
  def change
    create_table :goals do |t|
      t.string :name
      t.references :goalable, polymorphic: true
      t.integer :goal_type
      t.integer :goal_timeframe
      t.float :target
      t.jsonb :settings, null: false, default: '{}'

      t.timestamps
    end
  end
end
