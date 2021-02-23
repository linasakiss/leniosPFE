module Stock
  class ProductsController < StockController
    can_edit_on_the_spot is_allowed: :check_edit_default_warehouse_access

    def overview
      @products = Product.all
    end

    def show
      @products = Product.all
      @product = Product.find params[:id]
      @association = Association.new
      @warehouses = Warehouse.all
      @production = @product.productions.new
    end

    private

    def check_edit_default_warehouse_access(_object, _field)
      user_has_role_admin?
    end
  end
end
