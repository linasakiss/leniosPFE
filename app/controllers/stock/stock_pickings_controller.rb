module Stock
  class StockPickingsController < StockController
    before_action :authenticate_user!
    def index
      @stock_pickings = StockPicking.includes(:product, :origin_location, :destination_location, :origin_document).group_by(&:origin_document)
      @total_stock_pickings = StockPicking.count
      @open_stock_pickings = StockPicking.where(status: 'open').count
      @partial_stock_pickings = StockPicking.where(status: 'partial').count
    end

    def overview
      @stock_pickings = StockPicking.includes(:product, :origin_location, :destination_location, :origin_document).group_by(&:origin_document)
      @total_stock_pickings = StockPicking.count
      @open_stock_pickings = StockPicking.where(status: 'open').count
      @partial_stock_pickings = StockPicking.where(status: 'partial').count
    end

    def smart_scan
      res = SmartScanService.new(params[:value]).call

      respond_to do |format|
        format.json { render json: res.to_json, status: :ok }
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
        if @batch
          format.json { render json: @batch }
        else
          format.json { render json: { error: 'Batch not found' }, status: :not_found }
        end
      end
    end

    def available_batch_quantity_and_warehouse_id
      batch = Batch.find_by(id: params[:id])
      @available_quantity = batch.quantity - batch.locked_quantity
      @origin_location_id = batch.transactions.last&.warehouse_id
      @available_batch_quantity_and_warehouse_id = { "available_quantity": @available_quantity, "origin_location_id": @origin_location_id }
      respond_to do |format|
        format.json { render json: @available_batch_quantity_and_warehouse_id }
      end
    end

    def new
      @stock_picking = StockPicking.new(status: 0)
      @order = Order.find(params[:order_id])
      @workorder = Workorder.find(params[:workorder_id])
      @production = Production.find(params[:production])
      @batch = Batch.find(params[:batch])
      @batches = product.batches.available
    end

    def edit
      @stock_picking = StockPicking.find(params[:id])
    end

    def new_transaction
      @stock_picking = StockPicking.find(params[:stock_picking_id])
      @transaction = Transaction.new
      @products = Product.select(:id, :code, :name)
      @warehouses = Warehouse.undeleted_warehouse.without_parent
      @batches = Batch.available
      @transactions_quantity = Transaction.where(stock_picking_id: @stock_picking.id).sum(:quantity)

      if @stock_picking.product_id.present?
        @transaction.product_id = @stock_picking.product_id
      end

      if params[:product_id]
        product = Product.find(params[:product_id])
        @transaction.product = product
        @batches = product.batches.available
      else
        @transaction.product_id ||= @stock_picking.product_id
        @batches = Product.find(@transaction.product_id).batches.available if @transaction.product_id
      end
    end

    def create_transaction
      @stock_picking = StockPicking.find(params[:transaction][:stock_picking_id])
      @products = Product.select(:id, :code, :name)
      @warehouses = Warehouse.undeleted_warehouse.without_parent
      @batches = Batch.available
      @transaction = current_user.transactions.new(transaction_params)

      if @stock_picking.status == 'completed'
        redirect_to stock_pickings_new_transaction_stock_stock_pickings_path(stock_picking_id: @stock_picking.id, transaction_type: params[:transaction][:transaction_type]), alert: 'Stock picking quantity already completed. Cannot create more transactions.'
        return
      end

      if params[:scanned_product_id].present?
        scanned_product_id = params[:scanned_product_id].to_s
        if scanned_product_id != @stock_picking.product_id.to_s
          redirect_to stock_pickings_new_transaction_stock_stock_pickings_path(
            stock_picking_id: @stock_picking.id,
            transaction_type: params[:transaction][:transaction_type]
          ), alert: 'Scanned product does not match the selected stock picking product. Please check your inputs.'
          return
        end
      end

      if params[:scanned_batch_id].present?
        batch = Batch.find_by(id: params[:scanned_batch_id])
        if batch && transaction_params[:quantity].to_f > batch.quantity
          redirect_to stock_pickings_new_transaction_stock_stock_pickings_path(stock_picking_id: @stock_picking.id, transaction_type: params[:transaction][:transaction_type]), alert: "The quantity cannot exceed the batch quantity (#{batch.quantity})."
          return
        elsif batch
          @transaction.batch = batch
        else
          redirect_to stock_pickings_new_transaction_stock_stock_pickings_path(stock_picking_id: @stock_picking.id, transaction_type: params[:transaction][:transaction_type]), alert: 'Batch not found with scanned_batch_id.'
          return
        end
      end

      if params[:transaction][:transaction_type] == 'in'
        if params[:transaction][:quantity].to_f > @stock_picking.remaining_quantity
          redirect_to stock_pickings_new_transaction_stock_stock_pickings_path(
            stock_picking_id: @stock_picking.id,
            transaction_type: params[:transaction][:transaction_type]
          ), alert: "Transaction quantity cannot exceed the stock picking remaining quantity.(#{@stock_picking.remaining_quantity})"
          return
        end
        batch_attributes = transaction_params[:batch_attributes]
        batch = Batch.new(batch_attributes)
        batch.product_id = @transaction.product_id
        batch.quantity = @transaction.quantity

        if batch.valid?
          batch.save!
          @transaction.batch = batch
          if @transaction.batch
            @transaction.batch.product = @transaction.product
          end
        else
          redirect_to stock_pickings_new_transaction_stock_stock_pickings_path(
            stock_picking_id: @stock_picking.id,
            transaction_type: params[:transaction][:transaction_type]
          ), alert: "Batch creation failed: #{batch.errors.full_messages.join(', ')}"
          return
        end
      end

      if params[:transaction][:transaction_type] == 'out'
        batch = Batch.find_by(id: params[:transaction][:batch_id])
        if batch && transaction_params[:quantity].to_f > batch.quantity
          redirect_to stock_pickings_new_transaction_stock_stock_pickings_path(stock_picking_id: @stock_picking.id, transaction_type: params[:transaction][:transaction_type]), alert: "The quantity cannot exceed the batch quantity (#{batch.quantity})."
          return
        elsif batch
          @transaction.batch = batch
        else
          redirect_to stock_pickings_new_transaction_stock_stock_pickings_path(stock_picking_id: @stock_picking.id, transaction_type: params[:transaction][:transaction_type]), alert: 'Batch not found with batch_id.'
          return
        end
      end

      @transaction.transaction_type = params[:transaction][:transaction_type]
      @transaction.warehouse_id = params[:transaction][:warehouse_id]
      @transaction.date = Time.zone.now if transaction_params[:date].blank?

      Transaction.transaction do
        if @transaction.save
          update_remaining_quantity(@stock_picking)
          redirect_to stock_operator_view_path, notice: 'Transaction created successfully.'
        else
          @products = Product.select(:id, :code, :name)
          @warehouses = Warehouse.undeleted_warehouse.without_parent
          @batches = Batch.available
          redirect_to stock_pickings_new_transaction_stock_stock_pickings_path(stock_picking_id: @stock_picking.id, transaction_type: params[:transaction][:transaction_type]), alert: @transaction.errors.full_messages.join(', ')
        end
      end
    end

    def update_remaining_quantity(stock_picking)
      transactions_quantity = Transaction.where(stock_picking_id: stock_picking.id).sum(:quantity)

      stock_picking.remaining_quantity = stock_picking.quantity - transactions_quantity

      if transactions_quantity && transactions_quantity < stock_picking.quantity
        stock_picking.status = 1
      elsif transactions_quantity && transactions_quantity >= stock_picking.quantity
        stock_picking.status = 2
      end
      stock_picking.save
    end

    def update
      @stock_picking = StockPicking.find(params[:id])
      scanned_batch_id = params[:scanned_batch_id]
      scanned_product_id = params[:scanned_product_id]

      if scanned_batch_id != @stock_picking.batch_id.to_s || scanned_product_id != @stock_picking.product_id.to_s
        flash.now[:alert] = 'Scanned batch or product does not match the selected stock picking. Please check your inputs.'
        render :edit and return
      end

      stock_picking_params_with_product = stock_picking_params.except(:product_id).merge(product_id: @stock_picking.product_id)

      if @stock_picking.origin_location_type == 'Warehouse'
        available_quantity = WarehousesProduct.where(product_id: @stock_picking.product_id, warehouse_id: @stock_picking.origin_location_id).pluck(:quantity).first.to_f
      elsif @stock_picking.origin_location_type == 'Machine'
        available_quantity = Production.where(id: @stock_picking.origin_document_id).first.quantity.to_f
      end

      if stock_picking_params_with_product[:quantity].to_f > available_quantity
        flash.now[:alert] = "The quantity cannot exceed the available stock (#{available_quantity})."
        render :edit and return
      end

      if @stock_picking.update(stock_picking_params_with_product)
        result = create_transaction_from_scan(@stock_picking.id, scanned_batch_id, scanned_product_id)
        update_remaining_quantity(@stock_picking)
        if result[:success]
          if result[:action] == :created
            redirect_to stock_stock_picking_path(@stock_picking), notice: 'Stock Picking updated and transaction created successfully.'
          elsif result[:action] == :updated
            redirect_to stock_stock_picking_path(@stock_picking), notice: 'Stock Picking and transaction updated successfully.'
          end
        else
          flash.now[:alert] = result[:message]
          render :edit and return
        end
      else
        flash.now[:alert] = @stock_picking.errors.full_messages.join(', ')
        render :edit
      end
    end

    def create_transaction_from_scan(stock_picking_id, _scanned_batch_id, _scanned_product_id)
      stock_picking = StockPicking.find(stock_picking_id)

      unless current_user
        return { success: false, message: 'No user logged in. Transaction creation failed.' }
      end

      transaction_type = map_transaction_type(stock_picking.origin_document_type)
      warehouse_id = map_warehouse(stock_picking.origin_location_id, stock_picking.origin_location_type, stock_picking.batch_id)

      existing_transaction = Transaction.find_by(stock_picking_id: stock_picking.id)

      if existing_transaction
        if existing_transaction.update(
          product_id: stock_picking.product_id,
          transaction_type: transaction_type,
          quantity: stock_picking.quantity,
          warehouse_id: warehouse_id,
          user_id: current_user.id,
          transactorable_type: 'User',
          transactorable_id: current_user.id
        )
          { success: true, message: 'Transaction successfully updated.', action: :updated }
        else
          Rails.logger.error("Transaction update failed: #{existing_transaction.errors.full_messages.join(', ')}")
          { success: false, message: "Failed to update transaction: #{existing_transaction.errors.full_messages.join(', ')}" }
        end
      else
        new_transaction = Transaction.new(
          product_id: stock_picking.product_id,
          transaction_type: transaction_type,
          quantity: stock_picking.quantity,
          warehouse_id: warehouse_id,
          user_id: current_user.id,
          transactorable_type: 'User',
          transactorable_id: current_user.id,
          stock_picking_id: stock_picking.id
        )

        return { success: true, message: 'Transaction successfully created.', action: :created } if new_transaction.save

        Rails.logger.error("Transaction creation failed: #{new_transaction.errors.full_messages.join(', ')}")
        { success: false, message: "Failed to create transaction: #{new_transaction.errors.full_messages.join(', ')}" }

      end
    end

    def map_transaction_type(origin_document_type)
      case origin_document_type
      when 'Production'
        'in'
      else
        'out'
      end
    end

    def map_warehouse(origin_location_id, origin_location_type, batch_id)
      if origin_location_type == 'Production'
        Batch.find(batch_id).warehouse_id
      else
        origin_location_id
      end
    end

    def show
      @stock_picking = StockPicking.find(params[:id])
      @transactions_quantity = Transaction.where(stock_picking_id: @stock_picking.id).sum(:quantity)
    end

    def create
      @stock_picking = StockPicking.new(stock_picking_params)
      if @stock_picking.save
        redirect_to stock_stock_pickings_path, notice: 'Stock Picking créé avec succès.'
      else
        render :new
        flash.now[:alert] = @stock_picking.errors.full_messages.join(', ')
      end
    end

    def destroy
      @stock_picking = StockPicking.find(params[:id])
      @stock_picking.destroy
      redirect_to stock_stock_pickings_path, notice: 'Stock Picking supprimé avec succès.'
    end

    def create_automatic
      @order = Order.find(params[:order_id])

      if params[:demand_line_item_id].present?
        demand_line_item = DemandLineItem.find(params[:demand_line_item_id])

        batch = Batch.where(product_id: demand_line_item.product_id)
                     .order(expiration_date: :asc)
                     .first

        # unless batch
        #   batch = Batch.where(product_id: demand_line_item.product_id)
        #                .order(created_at: :asc)
        #                .first
        # end

        origin_location_id = if batch
                               batch.transactions.last&.warehouse_id
                             else
                               WarehousesProduct.where(product_id: demand_line_item.product_id)
                                                .order(quantity: :desc)
                                                .first&.warehouse_id
                             end
        if StockPicking.exists?(product_id: demand_line_item.product_id, origin_document_id: @order.id, origin_document_type: 'Order')
          redirect_to order_path(@order.id), alert: 'Stock Picking already exists for this demand line item.'
        else
          @stock_picking = StockPicking.new(
            product_id: demand_line_item.product_id,
            origin_document_type: 'Order',
            origin_document_id: @order.id,
            quantity: demand_line_item.quantity,
            origin_location_type: 'Warehouse',
            origin_location_id: origin_location_id,
            remaining_quantity: demand_line_item.quantity,
            status: 0
          )

          if @stock_picking.save
            redirect_to order_path(@order.id), notice: 'Stock Picking créé avec succès.'
          else
            redirect_to order_path(@order.id), alert: 'Échec de la création du Stock Picking.'
          end
        end

      elsif @order.demand_line_items.all? { |item| StockPicking.exists?(product_id: item.product_id, origin_document_id: @order.id, origin_document_type: 'Order') }
        redirect_to stock_stock_pickings_path, alert: 'Stock Picking already exists for this Order.'

      else
        @order.demand_line_items.each do |item|
          next if StockPicking.exists?(product_id: item.product_id, origin_document_id: @order.id, origin_document_type: 'Order')

          batch = Batch.where(product_id: item.product_id)
                       .order(expiration_date: :asc)
                       .first

          # unless batch
          #   batch = Batch.where(product_id: item.product_id)
          #                .order(created_at: :asc)
          #                .first
          # end

          origin_location_id = if batch
                                 batch.transactions.last&.warehouse_id
                               else
                                 WarehousesProduct.where(product_id: item.product_id)
                                                  .order(quantity: :desc)
                                                  .first&.warehouse_id
                               end

          @stock_picking = StockPicking.new(
            product_id: item.product_id,
            origin_document_type: 'Order',
            origin_document_id: @order.id,
            quantity: item.quantity,
            origin_location_type: 'Warehouse',
            origin_location_id: origin_location_id,
            remaining_quantity: item.quantity,
            status: 0
          )

          unless @stock_picking.save
            redirect_to stock_stock_pickings_path, alert: 'Échec de la création du Stock Picking.'
            next
          end
        end

        redirect_to stock_stock_pickings_path, notice: 'Stock Picking(s) créé(s) avec succès.'
      end
    end

    def create_automatic_from_workorder
      @workorder = Workorder.find(params[:workorder_id])

      if @workorder.product.default_bom.nil? || @workorder.product.default_bom.associations.empty?
        redirect_to request.referer, alert: "This workorder doesn't have an association."
        return
      end

      if params[:association_id].present?
        association = @workorder.product.default_bom.associations.find(params[:association_id])

        batch = Batch.where(product_id: association.component_id)
                     .order(expiration_date: :asc)
                     .first
        # unless batch
        #   batch = Batch.where(product_id: association.component_id)
        #                .order(created_at: :asc)
        #                .first
        # end
        origin_location_id = if batch
                               batch.transactions.last&.warehouse_id
                             else
                               WarehousesProduct.where(product_id: association.component_id)
                                                .order(quantity: :desc)
                                                .first&.warehouse_id
                             end

        if StockPicking.exists?(product_id: association.component_id, origin_document_id: @workorder.id, origin_document_type: 'Workorder')
          redirect_to request.referer, alert: 'Stock Picking already exists for this association.'
        else
          @stock_picking = StockPicking.new(
            product_id: association.component_id,
            origin_document_type: 'Workorder',
            origin_document_id: @workorder.id,
            quantity: association.proportion * @workorder.quantity.to_f,
            origin_location_type: 'Warehouse',
            origin_location_id: origin_location_id,
            destination_location_type: 'Machine',
            destination_location_id: @workorder&.machine_id,
            remaining_quantity: association.proportion * @workorder.quantity.to_f,
            status: 0
          )

          if @stock_picking.save
            redirect_to request.referer, notice: 'Stock Picking créé avec succès.'
          else
            redirect_to request.referer, alert: 'Échec de la création du Stock Picking.'
          end
        end

      elsif @workorder.product.default_bom.associations.all? { |assoc| StockPicking.exists?(product_id: assoc.component_id, origin_document_id: @workorder.id, origin_document_type: 'Workorder') }
        redirect_to stock_stock_pickings_path, alert: 'Stock Picking already exists for this Workorder.'
      else
        @workorder.product.default_bom.associations.each do |wassociation|
          next if StockPicking.exists?(product_id: wassociation.component_id, origin_document_id: @workorder.id, origin_document_type: 'Workorder')

          batch = Batch.where(product_id: wassociation.component_id)
                       .order(expiration_date: :asc)
                       .first
          # unless batch
          #   batch = Batch.where(product_id: wassociation.component_id)
          #                .order(created_at: :asc)
          #                .first
          # end
          origin_location_id = if batch
                                 batch.transactions.last&.warehouse_id
                               else
                                 WarehousesProduct.where(product_id: wassociation.component_id)
                                                  .order(quantity: :desc)
                                                  .first&.warehouse_id
                               end
          @stock_picking = StockPicking.new(
            product_id: wassociation.component_id,
            origin_document_type: 'Workorder',
            origin_document_id: @workorder.id,
            quantity: wassociation.proportion * @workorder.quantity.to_f,
            origin_location_type: 'Warehouse',
            origin_location_id: origin_location_id,
            destination_location_type: 'Machine',
            destination_location_id: @workorder&.machine_id,
            status: 0,
            remaining_quantity: wassociation.proportion * @workorder.quantity.to_f
          )

          unless @stock_picking.save
            redirect_to stock_stock_pickings_path, alert: 'Échec de la création du Stock Picking.'
            next
          end
        end

        redirect_to stock_stock_pickings_path, notice: 'Stock Picking(s) créé(s) avec succès.'
      end
    end

    def create_automatic_from_production
      @production = Production.find(params[:production])

      if StockPicking.exists?(product_id: @production.product_id, origin_document_id: @production.id, origin_document_type: 'Production')
        redirect_to production_path(@production.id), alert: 'Stock Picking already exists for this production.'
      else
        batch = Batch.where(product_id: @production.product_id)
                     .order(expiration_date: :asc)
                     .first

        # unless batch
        #   batch = Batch.where(product_id: @production.product_id)
        #                .order(created_at: :asc)
        #                .first
        # end

        @stock_picking = StockPicking.new(
          product_id: @production.product_id,
          origin_document_type: 'Production',
          origin_document_id: @production.id,
          quantity: @production.quantity,
          batch_id: batch&.id,
          origin_location_type: 'Machine',
          origin_location_id: @production.machine_id,
          destination_location_type: 'Warehouse',
          remaining_quantity: @production.quantity,
          status: 0
        )
        if @stock_picking.save
          redirect_to stock_stock_pickings_path, notice: 'Stock Picking créé avec succès.'
        else
          redirect_to production_path(@production.id), alert: 'Échec de la création du Stock Picking.'
        end
      end
    end

    def create_automatic_from_deliverynote
      @delivery_note = DeliveryNote.find(params[:delivery_note_id])

      if params[:transaction_id].present?
        transaction = @delivery_note.transactions.find(params[:transaction_id])
        batch = Batch.where(product_id: transaction.product_id)
                     .order(expiration_date: :asc)
                     .first

        # unless batch
        #   batch = Batch.where(product_id: transaction.product_id)
        #                .order(created_at: :asc)
        #                .first
        # end
        if StockPicking.exists?(product_id: transaction.product_id, origin_document_id: @delivery_note.id, origin_document_type: 'DeliveryNote')
          redirect_to request.referer, alert: 'Stock Picking already exists for this Transaction.'
        else
          @stock_picking = StockPicking.new(
            product_id: transaction.product_id,
            origin_document_type: 'DeliveryNote',
            origin_document_id: @delivery_note.id,
            quantity: transaction.quantity,
            origin_location_type: 'Warehouse',
            origin_location_id: @delivery_note.warehouse_id,
            remaining_quantity: twarehouse_idransaction.quantity,
            status: 0
          )

          if @stock_picking.save
            redirect_to delivery_note_path(@delivery_note.id), notice: 'Stock Picking created successfully.'
          else
            redirect_to delivery_note_path(@delivery_note.id), alert: 'Failed to create Stock Picking.'
          end
        end

      elsif @delivery_note.transactions.all? { |trans| StockPicking.exists?(product_id: trans.product_id, origin_document_id: @delivery_note.id, origin_document_type: 'DeliveryNote') }
        redirect_to stock_stock_pickings_path, alert: 'Stock Picking already exists for this DeliveryNote.'

      else
        @delivery_note.transactions.each do |trans|
          next if StockPicking.exists?(product_id: trans.product_id, origin_document_id: @delivery_note.id, origin_document_type: 'DeliveryNote')

          batch = Batch.where(product_id: trans.product_id)
                       .order(expiration_date: :asc)
                       .first

          # unless batch
          #   batch = Batch.where(product_id: trans.product_id)
          #                .order(created_at: :asc)
          #                .first
          # end
          @stock_picking = StockPicking.new(
            product_id: trans.product_id,
            origin_document_type: 'DeliveryNote',
            origin_document_id: @delivery_note.id,
            quantity: trans.quantity,
            origin_location_type: 'Warehouse',
            origin_location_id: @delivery_note.warehouse_id,
            remaining_quantity: trans.quantity,
            status: 0
          )

          unless @stock_picking.save
            redirect_to stock_stock_pickings_path, alert: 'Échec de la création du Stock Picking.'
            next
          end
        end

        redirect_to stock_stock_pickings_path, notice: 'Stock Picking(s) créé(s) avec succès.'
      end
    end

    private

    def stock_picking_params
      params.require(:stock_picking).permit(
        :product_id, :origin_location_id, :origin_location_type,
        :destination_location_id, :destination_location_type, :batch_id, :status,
        :origin_document_id, :origin_document_type, :quantity, :scanned_batch_id, :scanned_product_id
      )
    end

    def transaction_params
      params.require(:transaction).permit(:stock_picking_id, :batch_id, :product_id, :quantity, :user_id, :transaction_type, :note, :warehouse_id, :scanned_batch_id, :scanned_product_id,
                                          batch_attributes: %i[id number supplier_id expiration_date production_date product_id foreign_number])
    end
  end
end
