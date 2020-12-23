module Stock
  class WarehousesProductsController < StockController
    before_action :find_warehouses_product

    def destroy
      warehouse = @warehouse_product.warehouse
      @warehouse_product.safe_destroy(current_user)
      redirect_to warehouse, notice: t('.notice')
    end

    private

    def find_warehouses_product
      @warehouse_product = WarehousesProduct.find(params[:id])
    end
  end
end
