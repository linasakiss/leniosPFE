module Backend
  class TransactionsController < BackendController
    before_action :set_warehouse, only: %i[show index new create new_in_place]
    before_action :set_transaction, only: [:show]
    before_action :set_transaction_data, only: %i[new_in_place]

    def index
      @transactions = @warehouse.transactions.order('created_at DESC').paginate(:page => params[:page], per_page: 10)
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
      if params[:product_name].present?
        product = @current_company.products.find_by(name: params[:product_name])
        return redirect_to @warehouse, alert: "L'article choisit n'a pas été trouvé. Veuillez tout d'abbord l'ajouter au systeme" if product.blank?
        @transaction.product = product
      end

      @transaction.user = current_user
      if @transaction.save
        update_destination_warehouse if params[:destination_warehouse_id]
        redirect_to @warehouse, notice: 'le Mouvement de stock a été crée avec succès'
      else
        redirect_to @warehouse, alert: 'Une erreur a eu lieu'
      end
    end

    private

    def set_transaction_data
      @order_id = params[:order_id] if params[:order_id]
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
      params.require(:transaction).permit(:product_id, :quantity, :transaction_type, :note, :order_id)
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
