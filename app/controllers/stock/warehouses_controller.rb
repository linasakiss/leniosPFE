module Stock
  class WarehousesController < StockController
    def overview
      @warehouses = Warehouse.all.filtred_params(params)
    end
  end
end
