class CreateDowntimeCategories < ActiveRecord::Migration[6.1]
  def change
    create_table :downtime_categories do |t|
      t.string :name

      t.timestamps
    end

    add_reference :downtimes, :downtime_category, foreign_key: true
    add_reference :downtime_issues, :downtime_category, foreign_key: true
    add_index :downtime_categories, :name, unique: true
  end
end
