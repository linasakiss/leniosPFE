class ProductsCategory < ApplicationRecord
  belongs_to :product, foreign_key: :product_uuid, primary_key: :uuid, inverse_of: :products_categories
  belongs_to :product_category, foreign_key: :product_category_uuid, primary_key: :uuid, inverse_of: :products_categories
end
