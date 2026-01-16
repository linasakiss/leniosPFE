class AddReferenceToProductCategories < ActiveRecord::Migration[6.1]
  def change
    add_column :product_categories, :reference, :string
    add_index  :product_categories, :reference, unique: true
  end
end
