module Bi
  module Manufacturing
    class ProductsController < BiController
      include BiHelper
      def index
        @productions = Production.joins(:product).where(products: { is_final_product: true }).filtred_params(params)
        @product_quantities = @productions.group('products.name').sum(:quantity)
        @product_durations = @productions.group('products.name').sum(:duration)
        @product_quantities_percentage = hash_to_percentage(@product_quantities)
      end

      def semi_finished
        @productions = Production.joins(:product).where(products: { is_semi_finished: true }).filtred_params(params)
        @product_quantities = @productions.group('products.name').sum(:quantity)
        @product_durations = @productions.group('products.name').sum(:duration)
        @product_quantities_percentage = hash_to_percentage(@product_quantities)
      end

      def productions
        @productions = Production.joins(:product).where(products: { is_semi_finished: true }).filtred_params(params) if params[:semi_finished]
        @productions = Production.joins(:product).where(products: { is_final_product: true }).filtred_params(params).filtred_params(params) if params[:final_product]
      end
    end
  end
end
