module Stock
  class ProductsController < StockController
    def overview
      @products = Product.all
    end

    def show
      @pure_product = Product.find params[:id]
      @products = Product.includes(:picture_attachment, :prices, :operations).all
      @product = Product.includes(operations: %i[operation_associations operations_machines document_attachment operation_quality_controls], productions: [:machine, :user, { order: :customer }], transactions: %i[batch quality_checks warehouse transactorable order delivery_note]).find(params[:id])
      @association = Association.new
      @warehouses = Warehouse.undeleted_warehouse
      @production = @product.productions.new
      @bom = Bom.find(params[:bom_id]) if params[:bom_id].present?
      @transactions = @product.transactions.order(date: :desc).first(20)
      @productions = @product.productions.last(20)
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
