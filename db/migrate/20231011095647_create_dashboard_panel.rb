class CreateDashboardPanel < ActiveRecord::Migration[6.1]
  def change
    create_table :dashboard_panels do |t|
      t.string :title
      t.string :css_class
      t.string :path
      t.integer :machine_id

      t.timestamps
    end
  end
end
