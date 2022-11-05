module Stock
  class ProductsImportsController < StockController
    def new
      @products_import = Importers::ProductsImport.new
    end

    def create
      @products_import = Importers::ProductsImport.new(products_import_params)
      if @products_import.save
        redirect_to overview_products_navigator_index_path, notice: t('.notice')
      else
        redirect_to overview_products_navigator_index_path, notice: t('.notice'), alert: t('.alert') + @products_import.errors.full_messages.join(', ')
      end
    end

    private

    def products_import_params
      params.require(:products_import).permit(:file, :is_component, :is_semi_finished, :is_final_product)
    end
  end
end
