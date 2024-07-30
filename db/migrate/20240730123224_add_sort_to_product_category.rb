class AddSortToProductCategory < ActiveRecord::Migration[6.1]
  def change
    add_column :product_categories, :sort, :integer
  end
end
