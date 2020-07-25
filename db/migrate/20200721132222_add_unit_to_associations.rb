class AddUnitToAssociations < ActiveRecord::Migration[5.2]
  def change
    add_column :associations, :unit, :string, default: "pcs"
    add_column :associations, :wastable, :boolean , default: false
  end
end
