class CreatePanels < ActiveRecord::Migration[6.1]
  def change
    create_table :panels do |t|
      t.string :title
      t.string :css_class
      t.string :path
      t.integer :dashboard_id

      t.timestamps
    end
  end
end
