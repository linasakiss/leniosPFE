module Stock
  class ProductsImportsController < StockController
    def new
      @products_import = ProductsImport.new
    end

    def create
      @products_import = ProductsImport.new(params[:products_import])
      if @products_import.save
        redirect_to overview_products_navigator_index_path, notice: t('.notice')
      else
        render :new
      end
    end
  end
end
