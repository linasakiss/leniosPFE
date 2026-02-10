class AddSortToAreas < ActiveRecord::Migration[6.1]
  def change
    add_column :areas, :sort, :integer
  end
end
