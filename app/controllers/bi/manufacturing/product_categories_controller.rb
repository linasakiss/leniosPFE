module Bi
  module Manufacturing
    class ProductCategoriesController < BiController
      def index
        @categories_products_quantity = {}
        @categories_products_duration = {}
        @categories_products_labor_time = {}
        @colors = {}
        ProductCategory.where(final_product: true).each do |category|
          products_ids = category.products.pluck(:id)
          @categories_products_quantity[category.name] = Production.joins(:product).filtred_params(params).where(product_id: products_ids).group('products.name').sum(:quantity)
          @categories_products_duration[category.name] = Production.joins(:product).filtred_params(params).where(product_id: products_ids).group('products.name').sum(:duration)
          @categories_products_labor_time[category.name] = Production.joins(:product).filtred_params(params).where(product_id: products_ids).group('products.name').sum(:labor_time)
          @colors[category.name] = category.color
        end
      end
    end
  end
end
