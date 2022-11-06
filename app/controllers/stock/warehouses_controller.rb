module Stock
  class WarehousesController < StockController
    def overview
      @warehouses = Warehouse.filtred_params(params).order(id: :asc)
    end
  end
end
