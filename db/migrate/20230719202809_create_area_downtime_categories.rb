class CreateAreaDowntimeCategories < ActiveRecord::Migration[6.1]
  def change
    create_table :area_downtime_categories do |t|
      t.references :area, null: false, foreign_key: true
      t.references :downtime_category, null: false, foreign_key: true

      t.timestamps
    end
  end
end
