module Bi
  module Manufacturing
    class ProductsController < BiController
      include BiHelper
      def index
        @productions = Production.joins(:product).filtred_params(params)
        @product_quantities = @productions.group('products.name').sum(:quantity)
        @product_durations = @productions.group('products.name').sum(:duration)
        @product_quantities_percentage = hash_to_percentage(@product_quantities)
      end
    end
  end
end
