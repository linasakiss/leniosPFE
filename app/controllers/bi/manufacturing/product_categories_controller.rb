module Bi
  module Manufacturing
    class ProductCategoriesController < BiController
      def index
        @categories_products = ProductCategory.where(final_product: true).all
        @categories_products_quantity = {}
        @categories_products_duration = {}
        @categories_products_labor_time = {}
        @categories_products_defective_quantity = {}

        @colors = {}
        @categories_products.each do |category|
          products_ids = category.products.pluck(:id)
          @categories_products_quantity[category.name] = Production.joins(:product).filtred_params(params).where(product_id: products_ids).group('products.name').sum(:quantity)
          @categories_products_duration[category.name] = Production.joins(:product).filtred_params(params).where(product_id: products_ids).group('products.name').sum(:duration)
          @categories_products_labor_time[category.name] = Production.joins(:product).filtred_params(params).where(product_id: products_ids).group('products.name').sum(:labor_time)
          @categories_products_defective_quantity[category.name] = Production.joins(:product).filtred_params(params).where(product_id: products_ids).group('products.name').sum(:defective_quantity)
          @colors[category.name] = category.color
        end
        query_compared_period
      end

      private

      def query_compared_period
        @compared_categories_products_quantity = {}
        @compared_categories_products_duration = {}
        @compared_categories_products_labor_time = {}
        @compared_categories_products_defective_quantity = {}

        return if params[:compared_since].blank? || params[:compared_till].blank?

        @categories_products.each do |category|
          products_ids = category.products.pluck(:id)
          @compared_categories_products_quantity[category.name] = Production.joins(:product).filtred_params(compared_params).where(product_id: products_ids).group('products.name').sum(:quantity)
          @compared_categories_products_duration[category.name] = Production.joins(:product).filtred_params(compared_params).where(product_id: products_ids).group('products.name').sum(:duration)
          @compared_categories_products_labor_time[category.name] = Production.joins(:product).filtred_params(compared_params).where(product_id: products_ids).group('products.name').sum(:labor_time)
          @compared_categories_products_defective_quantity[category.name] = Production.joins(:product).filtred_params(params).where(product_id: products_ids).group('products.name').sum(:defective_quantity)
        end
      end

      def compared_params
        @compared_params ||= params.merge(since: params[:compared_since], till: params[:compared_till])
      end
    end
  end
end
