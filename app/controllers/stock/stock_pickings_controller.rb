module Stock
  class StockPickingsController < StockController
    before_action :authenticate_user!
    def index
      @stock_pickings = StockPicking.includes(:product, :origin_location, :destination_location, :origin_document).order(id: :desc).filtered_params(params).group_by(&:origin_document)
      @stock_picking = StockPicking.includes(:product).order(id: :desc).filtered_params(params)
      @total_stock_pickings = @stock_picking.count
      @open_stock_pickings = @stock_picking.where(status: 'open').count
      @partial_stock_pickings = @stock_picking.where(status: 'partial').count
    end

    def overview
      @stock_pickings = StockPicking.includes(:product, :origin_location, :destination_location, :origin_document).order(id: :desc).filtered_params(params).group_by(&:origin_document)
      @stock_picking = StockPicking.includes(:product).order(id: :desc).filtered_params(params)
      @total_stock_pickings = @stock_picking.count
      @open_stock_pickings = @stock_picking.where(status: 'open').count
      @partial_stock_pickings = @stock_picking.where(status: 'partial').count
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
      @users = User.undeleted_user.all
    end

    def edit
      @stock_picking = StockPicking.find(params[:id])
    end

    def new_transaction
      @stock_picking = StockPicking.find(params[:stock_picking_id])
      @transaction = Transaction.new
      @products = Product.where(id: @stock_picking.product_id).select(:id, :code, :name)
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

      if params[:batch_id]
        batch = Batch.find(params[:batch_id])
        @transaction.batch = batch
        inbound_transaction = batch.transactions.inbound.first
        @transaction.warehouse_id = inbound_transaction&.warehouse_id
        @batches = batch.product.batches.available if batch.product
      else
        @transaction.product_id ||= @stock_picking.product_id
        @batches = Product.find(@transaction.product_id).batches.available if @transaction.product_id
      end
    end

    def create_transaction
      @stock_picking = StockPicking.find(params[:transaction][:stock_picking_id])
      @products = Product.where(id: @stock_picking.product_id).select(:id, :code, :name)
      @warehouses = Warehouse.undeleted_warehouse.without_parent
      @transaction = current_user.transactions.new(transaction_params)

      if @stock_picking.status == 'completed'
        return redirect_to stock_pickings_new_transaction_stock_stock_pickings_path(stock_picking_id: @stock_picking.id, transaction_type: params[:transaction][:transaction_type]), alert: t('.stock_picking_quantity_already_completed_cannot_create_more_transactions')
      end

      if params[:scanned_product_id].present?
        scanned_product_id = params[:scanned_product_id].to_s
        if scanned_product_id != @stock_picking.product_id.to_s
          return redirect_to stock_pickings_new_transaction_stock_stock_pickings_path(stock_picking_id: @stock_picking.id, transaction_type: params[:transaction][:transaction_type]), alert: t('.scanned_product_does_not_match_the_selected_stock_picking_product_Please_check_your_inputs')
        end
      end

      if params[:scanned_batch_id].present?
        batch = Batch.find_by(id: params[:scanned_batch_id])
        if batch && transaction_params[:quantity].to_f > @stock_picking.remaining_quantity
          return redirect_to stock_pickings_new_transaction_stock_stock_pickings_path(stock_picking_id: @stock_picking.id, transaction_type: params[:transaction][:transaction_type]), alert: t('.quantity_cannot_exceed_batch_quantity', batch_quantity: batch.quantity)
        elsif batch
          @transaction.batch = batch
        else
          return redirect_to stock_pickings_new_transaction_stock_stock_pickings_path(stock_picking_id: @stock_picking.id, transaction_type: params[:transaction][:transaction_type]), alert: t('.batch_not_found_with_scanned_batch_id.')
        end
      end

      if params[:transaction][:product_id].present?
        product_id = params[:transaction][:product_id].to_s
        if product_id != @stock_picking.product_id.to_s
          return redirect_to stock_pickings_new_transaction_stock_stock_pickings_path(stock_picking_id: @stock_picking.id, transaction_type: params[:transaction][:transaction_type]), alert: t('.product_does_not_match_the_selected_stock_picking_product_Please_check_your_inputs')
        end
      end
      if params[:transaction][:transaction_type] == 'in'
        if params[:transaction][:quantity].to_f > @stock_picking.remaining_quantity
          return redirect_to stock_pickings_new_transaction_stock_stock_pickings_path(
            stock_picking_id: @stock_picking.id,
            transaction_type: params[:transaction][:transaction_type]
          ), alert: t('.transaction_quantity_cannot_exceed_the_stock_picking_remaining_quantity', remaining_quantity: @stock_picking.remaining_quantity)
        end
        batch_attributes = transaction_params[:batch_attributes]
        batch = Batch.new(batch_attributes)
        batch.product_id = @transaction.product_id
        batch.quantity = @transaction.quantity

        return redirect_to stock_pickings_new_transaction_stock_stock_pickings_path(stock_picking_id: @stock_picking.id, transaction_type: params[:transaction][:transaction_type]), alert: t('batch_creation_failed', errors: batch.errors.full_messages.join(', ')) unless batch.valid?

        batch.save!
        @transaction.batch = batch
        if @transaction.batch
          @transaction.batch.product = @transaction.product
        end

      end

      if params[:transaction][:transaction_type] == 'out'
        batch = Batch.find_by(id: params[:transaction][:batch_id])

        if batch.nil?
          return redirect_to stock_pickings_new_transaction_stock_stock_pickings_path(stock_picking_id: @stock_picking.id, transaction_type: params[:transaction][:transaction_type]), alert: t('batch_not_found_with_batch_id')
        end

        requested_quantity = transaction_params[:quantity].to_f
        remaining_quantity = @stock_picking.remaining_quantity.to_f
        if requested_quantity > batch.quantity
          return redirect_to stock_pickings_new_transaction_stock_stock_pickings_path(stock_picking_id: @stock_picking.id, transaction_type: params[:transaction][:transaction_type]), alert: t('quantity_cannot_exceed_batch_quantity', batch_quantity: batch.quantity)
        elsif requested_quantity > remaining_quantity
          return redirect_to stock_pickings_new_transaction_stock_stock_pickings_path(stock_picking_id: @stock_picking.id, transaction_type: params[:transaction][:transaction_type]), alert: t('quantity_cannot_exceed_remaining_quantity', remaining_quantity: @stock_picking.remaining_quantity)
        end

        @transaction.batch = batch
      end

      @transaction.transaction_type = params[:transaction][:transaction_type]
      @transaction.warehouse_id = params[:transaction][:warehouse_id]
      @transaction.date = Time.zone.now if transaction_params[:date].blank?
      source = params[:source]
      Transaction.transaction do
        if @transaction.save
          update_remaining_quantity(@stock_picking)
          redirect_path = if @stock_picking.remaining_quantity != 0
                            request.referer
                          elsif source == 'terminaloperator'
                            stock_operator_view_path
                          elsif source == 'alerte'
                            stock_picking_notifications_alerts_path
                          else
                            warehouse_notification_notifications_path
                          end
          redirect_to redirect_path, notice: t('.transaction_created_successfully')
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
      batch_id = params[:scanned_batch_id].presence || stock_picking_params[:batch_id]
      product_id = params[:scanned_product_id].presence || stock_picking_params[:product_id]

      if @stock_picking.batch_id && (batch_id != @stock_picking.batch_id.to_s || product_id != @stock_picking.product_id.to_s)
        flash.now[:alert] = t('.scanned_batch_or_product_does_not_match_the_selected_stock_picking_Please_check_your_inputs')
        render :edit and return
      end

      stock_picking_params_with_product = stock_picking_params.except(:product_id).merge(product_id: @stock_picking.product_id)
      #### this part of the controle of the quantity is commented so the transaction is only created from the terminal operator while waiting for the necessary changes to the documentation ####
      # if @stock_picking.origin_location_type == 'Warehouse'
      #   warehouse_id = stock_picking_params[:origin_location_id]
      #   available_quantity = WarehousesProduct.where(product_id: @stock_picking.product_id, warehouse_id: warehouse_id).pluck(:quantity).first.to_f
      # elsif @stock_picking.origin_location_type == 'Machine'
      #   available_quantity = Production.where(id: @stock_picking.origin_document_id).first.quantity.to_f
      # end

      # if stock_picking_params_with_product[:quantity].to_f > available_quantity
      #   flash.now[:alert] = t('.the_quantity_cannot_exceed_the_available_stock', available_quantity: available_quantity)
      #   render :edit and return
      # end

      if stock_picking_params_with_product[:quantity] != @stock_picking.quantity && @stock_picking.transactions.none?
        stock_picking_params_with_product[:remaining_quantity] = stock_picking_params_with_product[:quantity].to_f
      elsif stock_picking_params_with_product[:quantity] != @stock_picking.quantity && @stock_picking.transactions
        transactions_quantity = Transaction.where(stock_picking_id: @stock_picking.id).sum(:quantity)
        stock_picking_params_with_product[:remaining_quantity] = stock_picking_params_with_product[:quantity].to_f - transactions_quantity
      end

      if @stock_picking.update(stock_picking_params_with_product)
        #### this part is commented so the transaction is only created from the terminal operator while waiting for the necessary changes to the documentation ####

        # result = create_transaction_from_scan(@stock_picking.id, batch_id, product_id)
        #  update_remaining_quantity(@stock_picking)
        # if result[:success]
        #   if result[:action] == :created
        #     redirect_to stock_stock_picking_path(@stock_picking), notice:  t('.stock_picking_updated_and_transaction_created_successfully')
        #   elsif result[:action] == :updated
        #     redirect_to stock_stock_picking_path(@stock_picking), notice:  t('.stock_picking_and_transaction_updated_successfully')
        #   end
        # else
        #   flash.now[:alert] = result[:message]
        #   render :edit and return
        # end
        redirect_to stock_stock_picking_path(@stock_picking), notice: t('.stock_picking_updated_successfully')
      else
        flash.now[:alert] = @stock_picking.errors.full_messages.join(', ')
        render :edit
      end
    end

    def create_transaction_from_scan(stock_picking_id, _scanned_batch_id, _scanned_product_id)
      stock_picking = StockPicking.find(stock_picking_id)

      unless current_user
        return { success: false, message: t('.no_user_logged_in_transaction_creation_failed') }
      end

      transaction_type = map_transaction_type(stock_picking.origin_document_type)
      warehouse_id = map_warehouse(stock_picking.origin_location_id, stock_picking.origin_document_type, stock_picking.batch_id)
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
          { success: true, message: t('.transaction_successfully_updated'), action: :updated }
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
        return { success: true, message: t('.transaction_successfully_created'), action: :created } if new_transaction.save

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

    def map_warehouse(origin_location_id, origin_document_type, _batch_id)
      if origin_document_type == 'Production'
        stock_picking_params[:destination_location_id]
      else
        origin_location_id
      end
    end

    def show
      @stock_picking = StockPicking.find(params[:id])
      @transactions_quantity = Transaction.where(stock_picking_id: @stock_picking.id).sum(:quantity)
      @batch = Batch.where(product_id: @stock_picking.product_id)
      @product = Product.where(id: @stock_picking.product_id)
    end

    def create
      @stock_picking = StockPicking.new(stock_picking_params)
      @stock_picking.status = 0
      @stock_picking.origin_document_type = 'User'
      @stock_picking.origin_document_id = current_user.id
      @stock_picking.remaining_quantity = stock_picking_params[:quantity].to_f
      if @stock_picking.save
        redirect_to stock_stock_pickings_path, notice: t('.stock_picking_created_successfully')
      else
        render :new
        flash.now[:alert] = @stock_picking.errors.full_messages.join(', ')
      end
    end

    def destroy
      @stock_picking = StockPicking.find(params[:id])
      @stock_picking.destroy
      redirect_to stock_stock_pickings_path, notice: t('.stock_picking_deleted_successfully')
    end

    def close_stockpicking
      @stock_picking = StockPicking.find_by(id: params[:id])
      if @stock_picking.nil?
        redirect_to stock_stock_pickings_path, notice: t('.stock_picking_not_found')
      elsif @stock_picking.update(status: 2)
        redirect_to stock_stock_picking_path(@stock_picking), notice: t('.stock_picking_closed_successfully')
      else
        redirect_to stock_stock_picking_path(@stock_picking), alert: t('.unable_to_close_stock_picking')
      end
    end

    def create_automatic
      @order = Order.find(params[:order_id])

      if params[:demand_line_item_id].present?
        demand_line_item = DemandLineItem.find(params[:demand_line_item_id])

        batch = Batch.where(product_id: demand_line_item.product_id).order(expiration_date: :asc).first

        batch ||= Batch.where(product_id: demand_line_item.product_id)
                       .order(created_at: :asc)
                       .first

        origin_location_id = if batch && batch.transactions.present?
                               batch.transactions.last&.warehouse_id
                             else
                               WarehousesProduct.where(product_id: demand_line_item.product_id).order(quantity: :desc).first&.warehouse_id
                             end
        if StockPicking.exists?(product_id: demand_line_item.product_id, origin_document_id: @order.id, origin_document_type: 'Order')
          redirect_to order_path(@order.id), alert: t('.stock_picking_already_exists_for_this_demand_line_item')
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
          redirect_path = if @order.demand_line_items.count == 1
                            stock_stock_pickings_path
                          else
                            order_path(@order.id)
                          end
          if @stock_picking.save
            redirect_to redirect_path, notice: t('.stock_picking_created_successfully')
          else
            redirect_to order_path(@order.id), alert: t('.failed_to_create_stock_picking')
          end
        end
      elsif @order.demand_line_items.all? { |item| StockPicking.exists?(product_id: item.product_id, origin_document_id: @order.id, origin_document_type: 'Order') }
        redirect_to stock_stock_pickings_path, alert: t('.stock_picking_already_exists_for_this_Order')

      else
        @order.demand_line_items.each do |item|
          next if StockPicking.exists?(product_id: item.product_id, origin_document_id: @order.id, origin_document_type: 'Order')

          batch = Batch.where(product_id: item.product_id).order(expiration_date: :asc).first

          batch ||= Batch.where(product_id: item.product_id)
                         .order(created_at: :asc)
                         .first

          origin_location_id = if batch && batch.transactions.present?
                                 batch.transactions.last&.warehouse_id
                               else
                                 WarehousesProduct.where(product_id: item.product_id).order(quantity: :desc).first&.warehouse_id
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
            return redirect_to stock_stock_pickings_path, alert: t('.failed_to_create_stock_picking')
          end
        end

        redirect_to stock_stock_pickings_path, notice: t('.stock_picking_created_successfully')
      end
    end

    def create_automatic_from_workorder
      @workorder = Workorder.find(params[:workorder_id])

      if @workorder.product.default_bom.nil? || @workorder.product.default_bom.associations.empty?
        return redirect_to request.referer, alert: t(".this_workorder_doesn't_have_an_association")
      end

      if params[:association_id].present?
        association = @workorder.product.default_bom.associations.find(params[:association_id])

        batch = Batch.where(product_id: association.component_id).order(expiration_date: :asc).first

        batch ||= Batch.where(product_id: association.component_id)
                       .order(created_at: :asc)
                       .first
        origin_location_id = if batch && batch.transactions.present?
                               batch.transactions.last&.warehouse_id
                             else
                               WarehousesProduct.where(product_id: association.component_id).order(quantity: :desc).first&.warehouse_id
                             end

        if StockPicking.exists?(product_id: association.component_id, origin_document_id: @workorder.id, origin_document_type: 'Workorder')
          redirect_to request.referer, alert: t('.stock_picking_already_exists_for_this_association')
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
            redirect_to request.referer, notice: t('.stock_picking_created_successfully')
          else
            redirect_to request.referer, alert: t('.failed_to_create_stock_picking')
          end
        end

      elsif @workorder.product.default_bom.associations.all? { |assoc| StockPicking.exists?(product_id: assoc.component_id, origin_document_id: @workorder.id, origin_document_type: 'Workorder') }
        redirect_to request.referer, alert: t('.stock_picking_already_exists_for_this_workorder')
      else
        @workorder.product.default_bom.associations.each do |wassociation|
          next if StockPicking.exists?(product_id: wassociation.component_id, origin_document_id: @workorder.id, origin_document_type: 'Workorder')

          batch = Batch.where(product_id: wassociation.component_id).order(expiration_date: :asc).first
          batch ||= Batch.where(product_id: wassociation.component_id)
                         .order(created_at: :asc)
                         .first
          origin_location_id = if batch && batch.transactions.present?
                                 batch.transactions.last&.warehouse_id
                               else
                                 WarehousesProduct.where(product_id: wassociation.component_id).order(quantity: :desc).first&.warehouse_id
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
            return redirect_to request.referer, alert: t('.failed_to_create_stock_picking')
          end
        end

        redirect_to request.referer, notice: t('.stock_picking_created_successfully')
      end
    end

    def create_automatic_from_production
      @production = Production.find(params[:production])

      if StockPicking.exists?(product_id: @production.product_id, origin_document_id: @production.id, origin_document_type: 'Production')
        redirect_to production_path(@production.id), alert: t('.stock_picking_already_exists_for_this_production')
      else
        batch = Batch.where(product_id: @production.product_id).order(expiration_date: :asc).first

        batch ||= Batch.where(product_id: @production.product_id)
                       .order(created_at: :asc)
                       .first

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
          redirect_to stock_stock_pickings_path, notice: t('.stock_picking_created_successfully')
        else
          redirect_to production_path(@production.id), alert: t('.failed_to_create_stock_picking')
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

        batch ||= Batch.where(product_id: transaction.product_id)
                       .order(created_at: :asc)
                       .first
        if StockPicking.exists?(product_id: transaction.product_id, origin_document_id: @delivery_note.id, origin_document_type: 'DeliveryNote')
          redirect_to request.referer, alert: t('.stock_picking_already_exists_for_this_transaction')
        else
          @stock_picking = StockPicking.new(
            product_id: transaction.product_id,
            origin_document_type: 'DeliveryNote',
            origin_document_id: @delivery_note.id,
            quantity: transaction.quantity,
            origin_location_type: 'Warehouse',
            origin_location_id: @delivery_note.warehouse_id,
            remaining_quantity: transaction.quantity,
            status: 0
          )
          redirect_path = if @delivery_note.transactions.count == 1
                            stock_stock_pickings_path
                          else
                            delivery_note_path(@delivery_note.id)
                          end
          if @stock_picking.save
            redirect_to redirect_path, notice: t('.stock_picking_created_successfully')
          else
            redirect_to delivery_note_path(@delivery_note.id), alert: t('.failed_to_create_stock_picking')
          end
        end
      elsif @delivery_note.transactions.all? { |trans| StockPicking.exists?(product_id: trans.product_id, origin_document_id: @delivery_note.id, origin_document_type: 'DeliveryNote') }
        redirect_to stock_stock_pickings_path, alert: t('.stock_picking_already_exists_for_this_deliverynote')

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
            return redirect_to stock_stock_pickings_path, alert: t('.failed_to_create_stock_picking')
          end
        end
        redirect_to stock_stock_pickings_path, notice: t('.stock_picking_created_successfully')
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
      params.require(:transaction).permit(:stock_picking_id, :batch_id, :product_id, :quantity, :user_id, :transaction_type, :note, :warehouse_id, :scanned_batch_id, :scanned_product_id, :source,
                                          batch_attributes: %i[id number supplier_id expiration_date production_date product_id foreign_number])
    end
  end
end
