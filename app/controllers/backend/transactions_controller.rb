module Backend
  class TransactionsController < BackendController
    before_action :set_warehouse, only: [:show, :index, :new, :create]
    before_action :set_transaction, only: [:show , :index]

    def index
      @transactions = @warehouse.transactions.order('created_at DESC')
    end


    def show

    end

    def new
      @transaction = @warehouse.transactions.new
    end

    def edit
    end

    def create
      @transaction = @warehouse.transactions.new(transaction_params)
      if @transaction.save
        redirect_to @warehouse, notice: 'transaction has been created'
      else
        render :new, alert: 'an error has occured'
      end
    end

    def update
    @transaction  =  @transaction.update(transaction_params)
    end

    def destroy
    end

    private

    def set_transaction
        @transaction = @warehouse.transactions.find(params[:product_id])
    end

    def set_warehouse
      @warehouse = Warehouse.find(params[:warehouse_id])
    end

    def transaction_params
        params.require(:transaction).permit(:product_id, :quantity, :transaction_type, :note)
    end

  end
end
