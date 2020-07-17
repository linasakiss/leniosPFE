module Bi
  module Manufacturing
    class ProductsController < BiController
      def index
        @productions = Production.joins(:product).where("productions.created_at >= ? AND productions.created_at <= ?", date_since, date_till)
        @product_quantities = @productions.group('products.name').sum(:quantity)
        @product_durations = @productions.group('products.name').sum(:duration)
      end

      private

      def date_till
        params[:till].present? ? DateTime.parse(params[:till]).end_of_day : Date.today.end_of_day
      end

      def date_since
        params[:since].present? ? DateTime.parse(params[:since]).beginning_of_day : Date.today.beginning_of_day
      end
    end
  end
end
