module Bi
  module Stock
    class WarehousesController < BiController
      include BiHelper

      def index
        @warehouses = Warehouse.undeleted_warehouse
        @warehouses_products_inbound_quantity = {}
        @warehouses_products_outbound_quantity = {}
        @warehouses_transactions = {}

        @warehouses.each do |warehouse|
          @warehouses_products_inbound_quantity[warehouse] = warehouse.transactions.filtred_params(params).where(transaction_type: :in).group('products.name').sum(:quantity)
          @warehouses_products_outbound_quantity[warehouse] = warehouse.transactions.filtred_params(params).where(transaction_type: :out).group('products.name').sum(:quantity)
          @warehouses_transactions[warehouse] = warehouse.transactions.filtred_params(params)
        end
      end

      def transactions
        @transactions = Transaction.filtred_params(params)
      end
    end
  end
end
