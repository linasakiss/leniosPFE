module Stock
  class WarehousesController < StockController
    def overview
      @warehouses = Warehouse.where(parent_id: nil).filtred_params(params).order(id: :asc)
    end
  end
end
