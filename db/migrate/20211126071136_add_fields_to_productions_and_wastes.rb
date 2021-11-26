class AddFieldsToProductionsAndWastes < ActiveRecord::Migration[5.2]
  def change
    add_column :productions, :weight, :float
    add_column :wastes, :scrap_quantity, :float
    add_column :associations, :scrapable, :boolean, default: false
  end
end
