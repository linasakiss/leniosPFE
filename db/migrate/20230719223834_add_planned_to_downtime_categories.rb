class AddPlannedToDowntimeCategories < ActiveRecord::Migration[6.1]
  def change
    add_column :downtime_categories, :planned, :boolean, default: false
  end
end
