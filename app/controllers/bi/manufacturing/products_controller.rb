module Bi
  module Manufacturing
    class ProductsController < BiController
      include BiHelper
      def index
        @productions = Production.joins(:product).where(products: { is_final_product: true }).filtred_params(params)
        @product_quantities = @productions.group('products.name', 'products.reference').sum(:quantity)
        @product_durations = @productions.group('products.name').sum(:duration)
        @product_quantities_percentage = hash_to_percentage(@product_quantities)
        @production_report_selected = Production.find(params[:id]) if params[:id].present?
        @productions_per_date = Production.all.filtred_params(params)
        query_compared_period(true)
      end

      def semi_finished
        @productions = Production.joins(:product).where(products: { is_semi_finished: true }).filtred_params(params)
        @product_quantities = @productions.group('products.name', 'products.reference').sum(:quantity)
        @product_durations = @productions.group('products.name').sum(:duration)
        @product_quantities_percentage = hash_to_percentage(@product_quantities)
        query_compared_period(false)
      end

      def productions
        @productions = Production.joins(:product).where(products: { is_semi_finished: true }).filtred_params(params) if params[:semi_finished]
        @productions = Production.joins(:product).where(products: { is_final_product: true }).filtred_params(params).filtred_params(params) if params[:final_product]
      end

      private

      def query_compared_period(is_final_product)
        @compared_product_quantities = {}
        @compared_product_durations = {}
        @compared_quantities_percentage = {}

        return if params[:compared_since].blank? || params[:compared_till].blank?

        @productions = Production.joins(:product)
        @productions = is_final_product == true ? @productions.where(products: { is_final_product: true }) : @productions.where(products: { is_semi_finished: true })
        @productions = @productions.filtred_params(compared_params)

        @compared_product_quantities = @productions.group('products.name').sum(:quantity)
        @compared_product_durations = @productions.group('products.name').sum(:duration)
        @compared_quantities_percentage = hash_to_percentage(@compared_product_quantities)
      end

      def compared_params
        @compared_params ||= params.merge(since: params[:compared_since], till: params[:compared_till])
      end
    end
  end
end
