module Stock
  class WarehousesProductsController < StockController
    before_action :find_warehouses_product, only: %i[destroy update]

    def destroy
      warehouse = @warehouse_product.warehouse
      @warehouse_product.safe_destroy(current_user)
      redirect_to warehouse, notice: t('.notice')
    end

    def update
      if @warehouse_product.update(warehouses_product_params)
        redirect_to @warehouse_product.warehouse, notice: t('.update_notice')
      else
        render :edit
      end
    end

    private

    def find_warehouses_product
      @warehouse_product = WarehousesProduct.find(params[:id])
    end

    def warehouses_product_params
      params.permit(:description)
    end
  end
end
