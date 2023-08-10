module Stock
  class OperatorViewController < StockController
    def index
      @transactions = current_user.transactions.includes(:product, :warehouse).order(date: :desc).first(10)
    end

    def new_transaction
      @transaction = Transaction.new
      @products = Product.select(:id, :code, :name)
      @warehouses = Warehouse.undeleted_warehouse.without_parent
      @orders = Order.where(step: %w[pending production stocked])
    end

    def create_transaction
      @transaction = current_user.transactions.new(transaction_params)
      @transaction.batch.product = @transaction.product if @transaction.batch
      @transaction.date = Time.zone.now if transaction_params[:date].blank?

      Transaction.transaction do
        if @transaction.save
          update_destination_warehouse if params[:destination_warehouse_id]
          redirect_to stock_operator_view_path, notice: t('.success')
        else
          @products = Product.select(:id, :code, :name)
          @warehouses = Warehouse.undeleted_warehouse.select(:id, :name)
          @orders = Order.where(step: %w[pending production stocked])
          params[:transaction_type] = @transaction.transaction_type
          render :new_transaction
        end
      end
    end

    def find_by_code
      @product = Product.find_by(code: params[:code])

      respond_to do |format|
        format.json { render json: @product }
      end
    end

    private

    def transaction_params
      params.require(:transaction).permit(:product_id, :warehouse_id, :quantity, :transaction_type, :note, :order_id, :date, :batch_sync_link, :batch_id, batch_attributes: %i[id number supplier_id expiration_date production_date product_id])
    end
  end
end
