module Bi
  module Manufacturing
    class WastesController < BiController
      def index
        @categories_components_quantity = {}
        @categories_components_waste = {}
        @colors = {}
        ProductCategory.where(raw_material: true).each do |category|
          @categories_components_quantity[category.name] = ConsumedArticle.joins(product: :product_category).where(product_categories: { id: category.id }).filtred_params(params).group('products.name').sum(:quantity)
          @categories_components_waste[category.name] = Waste.joins(product: :product_category).filtred_params(params).where(product_categories: { id: category.id }).group('products.name').sum(:quantity)
          @colors[category.name] = category.color
        end
      end
    end
  end
end
