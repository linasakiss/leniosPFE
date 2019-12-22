module Stock
  class WarehousesController < StockController
    def overview
      @warehouses = Warehouse.all
    end
  end
end
