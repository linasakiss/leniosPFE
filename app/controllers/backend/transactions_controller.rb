module Backend
  class TransactionsController < BackendController
    before_action :set_warehouse, only: %i[show index new create]
    before_action :set_transaction, only: [:show]
    before_action :set_transaction_data, only: %i[new_in_place]

    def index
      @transactions = @warehouse.transactions.order('created_at DESC')
    end

    def show; end

    def new
      @transaction = @warehouse.transactions.new
    end

    def new_in_place
      @transaction = Transaction.new
    end

    def edit; end

    def create
      @transaction = @warehouse.transactions.new(transaction_params)
      if @transaction.save
        redirect_to @warehouse, notice: 'la transaction a été créée avec succès'
      else
        render :new, alert: 'Une erreur a eu lieu'
      end
    end

    def update
      @transaction = @transaction.update(transaction_params)
    end

    private

    def set_transaction_data
      @transaction_type = params[:type] if params[:type]
      @warehouse = @current_company.warehouses.find(params[:warehouse_id]) if params[:warehouse_id]
      @product = @current_company.products.find(params[:product_id]) if params[:product_id]
    end

    def set_transaction
      @transaction = @warehouse.transactions.find(params[:product_id])
    end

    def set_warehouse
      @warehouse = @current_company.warehouses.find(params[:warehouse_id])
    end

    def transaction_params
      params.require(:transaction).permit(:product_id, :quantity, :transaction_type, :note)
    end
  end
end
