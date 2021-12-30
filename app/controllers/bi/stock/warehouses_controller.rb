module Bi
  module Stock
    class WarehousesController < BiController
      include BiHelper

      def index
        @warehouses = Warehouse.all
        @warehouses_products_inbound_quantity = {}
        @warehouses_products_outbound_quantity = {}

        @warehouses.each do |warehouse|
          @warehouses_products_inbound_quantity[warehouse.name] = warehouse.transactions.filtred_params(params).where(transaction_type: :in).group('products.name').sum(:quantity)
          @warehouses_products_outbound_quantity[warehouse.name] = warehouse.transactions.filtred_params(params).where(transaction_type: :out).group('products.name').sum(:quantity)
        end
      end
    end
  end
end
