class AddFinalProductToCategories < ActiveRecord::Migration[5.2]
  def change
    add_column :product_categories, :final_product, :boolean, default: false
    add_column :product_categories, :raw_material, :boolean, default: false
  end
end
