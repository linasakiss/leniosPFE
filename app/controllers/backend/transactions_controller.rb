module Backend
  class TransactionsController < BackendController
    before_action :set_warehouse, only: %i[show index new create new_in_place edit update destroy]
    before_action :set_transaction_by_product, only: [:show]
    before_action :set_transaction, only: %i[edit update destroy]
    before_action :set_transaction_data, only: %i[new_in_place edit]

    def index
      @transactions = @warehouse.transactions.includes(:product, :user, :warehouse, :delivery_note, order: [:customer]).order('created_at DESC').paginate(page: params[:page], per_page: 100)
    end

    def show; end

    def new
      @transaction = @warehouse.transactions.new
    end

    def new_in_place
      @transaction = Transaction.new
    end

    def create
      @transaction = @warehouse.transactions.new(transaction_params)
      Transactions::Updater.product_finder(params[:product_name], @transaction)
      @transaction.date = Time.zone.now if transaction_params[:date].blank?
      return redirect_to @warehouse, alert: t('.alert') if @transaction.product.blank?
      
      Transaction.transaction do
        if @transaction.save
          update_destination_warehouse if params[:destination_warehouse_id]
          redirect_back(fallback_location: @warehouse, notice: t('.created'))
        else
          redirect_to @warehouse, alert: t('.alert_unknown')
        end
      end
    end

    def edit; end

    def update
      transaction_type = @transaction.transaction_type
      Transactions::Updater.reset_quantities(@transaction)
      product = Transactions::Updater.product_finder(params[:product_name], @transaction)

      return redirect_to @warehouse, alert: t('.transaction_alert') if product.blank?

      if @transaction.update(transaction_params.merge(product_id: product.id, transaction_type: transaction_type))
        return redirect_to @transaction.delivery_note if @transaction.delivery_note

        redirect_to @warehouse
      else
        render 'edit', alert: t('.alert')
      end
    end

   

    def destroy
      return redirect_to warehouse_transactions_path(@warehouse), alert: t('.not_admin') unless user_has_role_admin?

      if @transaction.destroy
        redirect_back(fallback_location: warehouse_transactions_path(@warehouse), notice: t('.notice'))
      else
        redirect_back(fallback_location: warehouse_transactions_path(@warehouse), alert: @transaction.errors.full_messages.join(', '))
      end
    end

    private

    def find_transaction
      @transaction = Transaction.find(params[:id])
    end

    def set_transaction_data
      @order_id = params[:order_id] if params[:order_id]
      @transaction_type = params[:type] if params[:type]
      @warehouse = Warehouse.find(params[:warehouse_id]) if params[:warehouse_id]
      @product = Product.find(params[:product_id]) if params[:product_id]
    end

    def set_transaction_by_product
      @transaction = @warehouse.transactions.find(params[:product_id])
    end

    def set_transaction
      @transaction = @warehouse.transactions.find(params[:id])
    end

    def set_warehouse
      @warehouse = Warehouse.find(params[:warehouse_id])
    end

    def transaction_params
      params.require(:transaction).permit(:product_id, :user_id, :product_name, :quantity, :transaction_type, :note, :order_id, :date)
    end

    def update_destination_warehouse
      destination_warehouse = Warehouse.find(params[:destination_warehouse_id])
      @transaction.update_column(:note, "#{t('.intern_transaction_to')}#{destination_warehouse.name}")
      destination_warehouse.products << @transaction.product unless destination_warehouse.products.include?(@transaction.product)
      destination_warehouse.transactions.create(
        product: @transaction.product,
        quantity: @transaction.quantity,
        transaction_type: 'in',
        date: @transaction.date,
        order_id: @transaction.order_id,
        user: current_user,
        note: "#{t('.intern_transaction_from')} #{@warehouse.name}"
      )
    end
  end
end
