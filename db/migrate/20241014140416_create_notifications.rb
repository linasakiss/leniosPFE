class CreateNotifications < ActiveRecord::Migration[6.1]
  def change
    create_table :notifications do |t|
      t.references :origin, polymorphic: true, null: false

      t.string :message
      t.timestamps
    end
  end
end
