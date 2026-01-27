module Stock
  class OperatorViewController < StockController
    def index
      @transactions = current_user.transactions.includes(:product, :warehouse, order: :customer).order(date: :desc).first(100)
    end

    def new_transaction
      @transaction = Transaction.new
      @products = Product.select(:id, :code, :name, :reference)
      @warehouses = Warehouse.undeleted_warehouse.without_parent
      @orders = Order.where(step: %w[pending production stocked])
      @batches = Batch.available.includes(:product, :supplier, transactions: :warehouse)

      return unless params[:product_id]

      @product = Product.find(params[:product_id])
      @transaction.product = @product

      @batches = @product.batches.available.includes(:product, :supplier, transactions: :warehouse)
    end

    def return_transaction
      @transaction = Transaction.new
      @products   = Product.select(:id, :code, :name, :reference)
      @warehouses = Warehouse.undeleted_warehouse.without_parent

      @selected_product_id     = params[:product_id]
      @selected_batch_id       = params[:batch_id]
      @selected_transaction_id = params[:return_transaction_id]

      if @selected_product_id.present?
        @product = Product.find(@selected_product_id)
        @transaction.product = @product
      end

      @batches = if @product.present?
                   @product.batches.recent_unavailable_or_available.includes(:supplier, transactions: :warehouse)
                 else
                   Batch.recent_unavailable_or_available.includes(:supplier, transactions: :warehouse)
                 end

      @transactions = if @selected_batch_id.present?
                        Transaction.where(batch_id: @selected_batch_id).includes(:warehouse, :product)
                      else
                        []
                      end

      if @selected_transaction_id.present?
        selected_tx = Transaction.find_by(id: @selected_transaction_id)

        if selected_tx
          @transaction.warehouse_id             = selected_tx.warehouse_id
          @transaction.next_quality_check_date  = selected_tx.next_quality_check_date
          @transaction.quality_check_validated  = selected_tx.quality_check_validated
        end
      end

      respond_to do |format|
        format.html
        format.turbo_stream
      end
    end

    def smart_scan
      res = SmartScanService.new(params[:value]).call

      respond_to do |format|
        format.json { render json: res.to_json, status: :ok }
      end
    end

    def create_transaction
      batch = Batch.find_by(number: transaction_params.dig('batch_attributes', 'number'))
      @transaction = current_user.transactions.new(transaction_params)
      if batch && batch.product != @transaction.product
        @products = Product.select(:id, :code, :name, :reference)
        @warehouses = Warehouse.undeleted_warehouse.select(:id, :name)
        @orders = Order.where(step: %w[pending production stocked])
        params[:transaction_type] = transaction_params[:transaction_type]
        flash[:alert] = t('.used_batch')
        render :new_transaction and return
      end
      if batch
        transaction_params.delete('batch_attributes')
        @transaction = current_user.transactions.new(transaction_params)
        @transaction.batch = batch
      else
        @transaction = current_user.transactions.new(transaction_params)
        @transaction.batch.product = @transaction.product if @transaction.batch
      end

      if params[:transaction][:batch_id].present?
        batch = Batch.find(params[:transaction][:batch_id])
        @transaction.batch = batch
      end

      if params[:transaction_return].present? && params[:transaction][:return_transaction_id].present?
        selected_tx = Transaction.find_by(id: params[:transaction][:return_transaction_id])
        if selected_tx
          @transaction.next_quality_check_date = selected_tx.next_quality_check_date
          @transaction.quality_check_validated = selected_tx.quality_check_validated
        end
      end

      @transaction.batch&.printer_id = @transaction.warehouse.printer_id if @transaction.warehouse&.printer&.present?
      @transaction.date = Time.zone.now if transaction_params[:date].blank?

      Transaction.transaction do
        if @transaction.save
          update_destination_warehouse if params[:destination_warehouse_id]
          if @current_company.tracaebility_feature && @transaction.batch.present?
            redirect_to batch_path(@transaction.batch), notice: t('.success')
          else
            redirect_to stock_operator_view_path, notice: t('.success')
          end
        else
          @products = Product.select(:id, :code, :name, :reference)
          @warehouses = Warehouse.undeleted_warehouse.select(:id, :name)
          @orders = Order.where(step: %w[pending production stocked])
          params[:transaction_type] = @transaction.transaction_type
          @batches = Batch.available.includes(:product, :supplier, transactions: :warehouse)
          if params[:product_id]
            @product = Product.find(params[:product_id])
            @transaction.product = @product
            @batches = @product.batches.available.includes(:product, :supplier, transactions: :warehouse)
          end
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

    def find_batch_by_number
      @batch = Batch.find_by(number: params[:number])

      respond_to do |format|
        format.json { render json: @batch }
      end
    end

    def find_warehouse_by_id
      id = params[:id]

      if id.blank? || id == 'undefined' || id == 'null'
        respond_to do |format|
          format.json { render json: { error: 'Invalid ID parameter' }, status: :bad_request }
        end
        return
      end

      @warehouse = Warehouse.undeleted_warehouse.find_by(id: id)

      respond_to do |format|
        if @warehouse
          format.json { render json: @warehouse, status: :ok }
        else
          format.json { render json: { error: 'Warehouse not found' }, status: :not_found }
        end
      end
    end

    def find_warehouse_by_uuid
      uuid = params[:uuid]

      if uuid.blank? || uuid == 'undefined' || uuid == 'null'
        respond_to do |format|
          format.json { render json: { error: 'Invalid UUID parameter' }, status: :bad_request }
        end
        return
      end

      @warehouse = Warehouse.undeleted_warehouse.find_by(uuid: uuid)

      respond_to do |format|
        if @warehouse
          format.json { render json: @warehouse, status: :ok }
        else
          format.json { render json: { error: 'Warehouse not found' }, status: :not_found }
        end
      end
    end

    def available_batch_quantity_and_warehouse_id
      batch = Batch.find_by(id: params[:id])

      @available_quantity = batch.quantity - batch.locked_quantity
      @warehouse_id = batch.transactions.last&.warehouse_id
      @available_batch_quantity_and_warehouse_id = { "available_quantity": @available_quantity, "warehouse_id": @warehouse_id }
      respond_to do |format|
        format.json { render json: @available_batch_quantity_and_warehouse_id }
      end
    end

    private

    def transaction_params
      params.require(:transaction).permit(:product_id, :warehouse_id, :quantity, :transaction_type, :note, :order_id, :date, :next_quality_check_date, :quality_check_validated, batch_attributes: %i[id number supplier_id expiration_date production_date product_id foreign_number])
    end
  end
end
