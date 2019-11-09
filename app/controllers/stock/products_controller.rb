module Stock
  class ProductsController < StockController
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
  end
end
