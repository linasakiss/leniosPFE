class AddDataToDowntimeCategories < ActiveRecord::Migration[6.1]
  def change
    add_column :downtime_categories, :data, :jsonb
  end
end
