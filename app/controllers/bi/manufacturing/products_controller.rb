module Bi
  module Manufacturing
    class ProductsController < BiController
      def index
        @productions = Production.joins(:product).filtred_params(params)
        @product_quantities = @productions.group('products.name').sum(:quantity)
        @product_durations = @productions.group('products.name').sum(:duration)
      end
    end
  end
end
