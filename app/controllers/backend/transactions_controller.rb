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
      @transaction.user = current_user
      if @transaction.save
        update_destination_warehouse if params[:destination_warehouse_id]
        redirect_to @warehouse, notice: 'le Mouvement de stock a été créée avec succès'
      else
        render :new, alert: 'Une erreur a eu lieu'
      end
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

    def update_destination_warehouse
      destination_warehouse = @current_company.warehouses.find(params[:destination_warehouse_id])
      @transaction.update(note: "transfert interne vers #{destination_warehouse.name}")
      destination_warehouse.products << @transaction.product unless destination_warehouse.products.include?(@transaction.product)
      destination_warehouse.transactions.create(product: @transaction.product,
                                                quantity: @transaction.quantity,
                                                transaction_type: 'in',
                                                user: @current_user,
                                                note: "transfert interne depuis #{@warehouse.name}")
    end
  end
end
