module Bi
  module Manufacturing
    class ProductsController < BiController
      def index
        @productions = Production.joins(:product).where("productions.created_at >= ? AND productions.created_at <= ?", params[:since], params[:till])
        @product_quantities = @productions.group('products.name').sum(:quantity)
        @product_durations = @productions.group('products.name').sum(:duration)
      end
    end
  end
end
