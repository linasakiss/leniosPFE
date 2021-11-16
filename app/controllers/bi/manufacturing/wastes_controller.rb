module Bi
  module Manufacturing
    class WastesController < BiController
      def index
        @categories_components_quantity = {}
        @categories_components_waste = {}
        @colors = {}
        ProductCategory.where(raw_material: true).each do |category|
          @categories_components_quantity[category.name] = ConsumedArticle.joins(product: :products_categories).where(products_categories: { product_category_uuid: category.uuid }).filtred_params(params).group('products.name').sum(:quantity)
          @categories_components_waste[category.name] = Waste.joins(product: :products_categories).filtred_params(params).where(products_categories: { product_category_uuid: category.uuid }).group('products.name').sum(:quantity)
          @colors[category.name] = category.color
        end
      end
    end
  end
end
