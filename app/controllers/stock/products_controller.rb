module Stock
  class ProductsController < StockController
    def overview
      @products = Product.all
    end

    def show
      @pure_product = Product.find params[:id]
      @products = Product.all
      @product = Product.find params[:id]
      @association = Association.new
      @warehouses = Warehouse.undeleted_warehouse
      @production = @product.productions.new
      @bom = Bom.find(params[:bom_id]) if params[:bom_id].present?
    end

    private

    def check_edit_default_warehouse_access(_object, _field)
      user_has_role_admin?
    end

    def product_params
      params.require(:product).permit(:name, :reference)
    end
  end
end
