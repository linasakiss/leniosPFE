module Stock
  class WarehousesController < StockController
    can_edit_on_the_spot

    def overview
      @warehouses = Warehouse.filtred_params(params).order(id: :asc)
    end
  end
end
