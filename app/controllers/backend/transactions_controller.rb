module Backend
  class TransactionsController < BackendController
    before_action :check_stock_permissions!
    before_action :set_warehouse, only: %i[show index new create new_in_place edit new_quality_control update destroy history deleted_transaction deleted_transactions quality_check_warehouse edit_quality_check_report_warehouse handle_quality_submit]
    before_action :set_transaction_by_product, only: [:show]
    before_action :set_transaction, only: %i[edit update destroy]
    before_action :set_transaction_data, only: %i[new_in_place new_quality_control edit]
    before_action :find_transactorable, only: %i[new create]
    before_action :decorate_transaction, only: %i[show edit update]
    before_action :decorate_batch, only: %i[edit update]
    before_action :set_paper_trail_whodunnit
    before_action :set_quality_check_report_data, only: %i[quality_check_warehouse edit_quality_check_report_warehouse]

    def user_for_paper_trail
      current_user.email
    end

    def deleted_transactions
      deleted_transactions = PaperTrail::Version.where(item_type: 'Transaction', event: 'destroy')
      @transactions = deleted_transactions.select { |deleted_transaction| deleted_transaction.reify if deleted_transaction.reify.warehouse_id == @warehouse.id }
    end

    def history
      @transaction = Transaction.find(params[:id])
      @product = Product.find(@transaction.product.id)
      @versions = @transaction.versions.includes(:item).reverse
    end

    def deleted_transaction
      version = PaperTrail::Version.find(params[:version_id])
      @transaction = version.reify
      @product = @transaction.product
      @versions = @transaction.versions.includes(:item)
    end

    def index
      @transactions = @warehouse.transactions.includes(:product, :user, :warehouse, :batch, :quality_checks, :delivery_note, order: [:customer]).ordred.filtred_params(params).paginate(page: params[:page], per_page: 100)
      @transactions.each { |t| t.quality_checks = t.quality_checks.select(&:assigned?) }
      @transaction_custom_props = CustomProperty.where(related_model: 'Transaction').to_a
    end

    def show; end

    def new
      @transaction = CustomPropertyDecorator.new(@warehouse.transactions.new)
      @batches = Batch.available
    end

    def handle_quality_submit
      @transactions = Transaction.where(product_id: params[:product_id], warehouse_id: @warehouse.id)
      if params[:checkable].present?
        @transaction = Transaction.find(params[:checkable])
      elsif params[:transaction_id].present?
        @transaction = Transaction.find(params[:transaction_id])
      end
      validate_transaction_quality_check(@transaction)

      visual_qty = @transaction.respond_to?(:visual_quantity) ? @transaction.visual_quantity : @transaction.quantity

      case params[:submit_type]
      when 'submit_transfer'
        redirect_to new_in_place_warehouse_transactions_path(
          warehouse_id: @warehouse.id,
          batch_id: @transaction.batch&.id,
          transaction_id: @transaction.id,
          product_id: @transaction.product.id,
          quantity: visual_qty,
          source: 'quality_controle',
          type: 'transfert',
          allow_rejected_batch_transactions: true
        )
      when 'submit_out_of_stock'
        redirect_to new_in_place_warehouse_transactions_path(
          warehouse_id: @warehouse.id,
          batch_id: @transaction.batch&.id,
          transaction_id: @transaction.id,
          product_id: @transaction.product.id,
          quantity: visual_qty,
          source: 'quality_controle',
          type: 'out',
          allow_rejected_batch_transactions: true
        )
      else
        redirect_to new_quality_control_warehouse_transactions_path(
          warehouse_id: @warehouse.id,
          checkable: @transactions.find(params[:transaction_id]),
          notice: t('.quality_control_validated')
        )
      end
    end

    def new_in_place
      @transaction = CustomPropertyDecorator.new(Transaction.new)
      @transaction_type = params[:type] || 'in'

      @products = if params[:product_id].present?
                    Product.where(id: params[:product_id])
                  elsif params[:type] == 'in'
                    Product.all
                  else
                    @warehouse.products
                  end

      @orders = Order.where(step: %w[stocked production pending delivered]).includes(:customer)
      @product = Product.find(params[:product_id]) if params[:product_id].present?
      @warehouse_batches = if params[:allow_rejected_batch_transactions] && params[:batch_id] && params[:transaction_id]
                             Batch.includes(:product, :supplier, transactions: :warehouse).where(id: params[:batch_id])
                           else
                             Batch.includes(:product, :supplier, transactions: :warehouse).joins(:transactions).where(transactions: { warehouse_id: @warehouse.id, transaction_type: :in }).available
                           end
      @warehouse_batches = @warehouse_batches.where(product_id: params[:product_id]) if params[:product_id].present?

      return if params[:batch_id].blank?

      @batch = Batch.find_by(id: params[:batch_id])
      @selected_batch = @batch&.id
      @selected_batch_product = @batch&.product
      @warehouse_batches = @warehouse_batches.where(product_id: @batch&.product)

      return if params[:transaction_id].blank?

      @tx = Transaction.find(params[:transaction_id])
    end

    def new_quality_control
      @warehouse = Warehouse.find(params[:warehouse_id])
      @products = @warehouse.products
      @transactions = Transaction.where(product_id: params[:product_id], warehouse_id: @warehouse.id).includes(:batch)
      @transactions = Transaction.filter_by_batch(@transactions)
      if params[:checkable].present?
        @transaction = Transaction.find(params[:checkable])
      elsif params[:transaction_id].present?
        @transaction = Transaction.find(params[:transaction_id])
      end

      @batch = @transaction.batch if @transaction&.batch_id.present?

      Operation.where(product_id: params[:product_id], operation_type: 'quality_control').each do |op|
        @op_quality = op.operation_quality_controls
      end

      return unless params[:name] == 'assigned_button'

      QualityCheck.where(checkable: @transaction, assigned: false).update_all(assigned: true)
    end

    def create_quality
      if params[:quality_check][:quantity].present?
        process_multiple_quality_checks
      else
        process_single_quality_check
      end
      redirect_to action: :new_quality_control, product_id: params[:product_id], transaction_id: params[:transaction_id]
    end

    def quality_check_report
      @quality_defect = QualityDefect.find(params[:quality_defect_id])
      @operation = Operation.find_by(product_id: params[:product_id], operation_type: 'quality_control')
      @operation_quality_control = OperationQualityControl.find_by(operation_id: @operation, quality_defect_id: @quality_defect)
      @report_quality_check = QualityCheck.where(quality_defect_id: params[:quality_defect_id], checkable_type: 'Transaction', control_type: '0', checkable_id: params[:checkable_id], assigned: false).order(created_at: :desc).paginate(page: params[:page], per_page: 50)
    end

    def quality_check_warehouse; end

    def edit_quality_check_report_warehouse; end

    def update_quality_check_warehouse
      quality_check = QualityCheck.find(params[:id])

      case params[:action_type]
      when 'reject'
        quality_check.update(conform: false)
      when 'validate'
        quality_check.update(conform: true)
      when 'update_note'
        quality_check.update(note: params[:note])
      when 'update_value'
        quality_check.update(value: params[:value])
      end

      redirect_to request.referer
    end

    def create
      creation_params = transaction_params.except(:next_quality_check_date, :quality_check_validated)

      @transaction = CustomPropertyDecorator.new(@warehouse.transactions.includes(:product, batch: [:product, :batch_group, { warehouse: :printers }]).new)
      @transaction.assign_attributes(creation_params)
      @transaction.transactorable = @transactorable
      @transaction.date = Time.zone.now if creation_params[:date].blank?

      return redirect_to @warehouse, alert: t('.alert') if @transaction.product.blank?

      if @transaction.transaction_type == 'in'
        if @transaction.batch
          CustomPropertyDecorator.new(@transaction.batch)
          @transaction.batch.assign_attributes(batch_params)
          @transaction.batch.product = @transaction.product
          @transaction.batch.printer_id = @transaction.warehouse.printer_id if @transaction.warehouse.printer.present?
        end
        @transaction.batch.product = @transaction.product if @transaction.batch
      else
        @transaction.batch_id = params[:transaction][:batch_id]
      end

      if @transaction.transaction_type == 'out'
        batch = @transaction.batch

        validated_qty = batch&.validated_quantity(@warehouse.id) || 0
        rejected_qty  = batch&.rejected_quantity(@warehouse.id)  || 0

        if current_company.quality_recheck_feature
          if @transaction.quantity.to_f <= validated_qty
            params[:allow_rejected_batch_transactions] = true

          else
            @products = if params[:product_id].present?
                          Product.where(id: params[:product_id])
                        elsif params[:type] == 'in'
                          Product.all
                        else
                          @warehouse.products
                        end

            @orders = Order.where(step: %w[stocked production pending delivered]).includes(:customer)
            @product = Product.find(params[:product_id]) if params[:product_id].present?
            @warehouse_batches = Batch.includes(:product, :supplier, transactions: :warehouse).joins(:transactions).where(transactions: { warehouse_id: @warehouse.id, transaction_type: :in }).available
            @warehouse_batches = @warehouse_batches.where(product_id: params[:product_id]) if params[:product_id].present?
            @transaction.errors.add(:quantity, t('.quantity_exceeds_validated', validated: validated_qty, rejected: rejected_qty))
            @transaction_type = params[:type] || (params[:destination_warehouse_id].present? ? 'transfert' : @transaction.transaction_type)
            @destination_warehouse_id = params[:destination_warehouse_id]
            return render :new_in_place, status: :unprocessable_entity
          end
        end
      end

      allow_rejected = ActiveModel::Type::Boolean.new.cast(params[:allow_rejected_batch_transactions])
      if !allow_rejected && @warehouse.transactions.where(batch_id: @transaction.batch_id, quality_check_validated: false).exists?
        return redirect_to @warehouse, alert: t('.batch_failed_quality_check')
      end

      Transaction.transaction do
        if @transaction.save
          in_transaction = update_destination_warehouse if params[:destination_warehouse_id]

          if params[:source] == 'quality_controle' && params[:transaction][:original_transaction].present?
            validated = ActiveModel::Type::Boolean.new.cast(params[:transaction][:quality_check_validated])
            next_date = params[:transaction][:next_quality_check_date]
            original_type = params[:transaction][:original_transaction_type]
            original_transaction_id = params[:transaction][:original_transaction].to_i
            original_transaction = Transaction.find_by(id: original_transaction_id)

            if original_type == 'transfert'
              in_transaction&.update(quality_check_validated: validated, next_quality_check_date: next_date)
              if in_transaction && original_transaction
                in_transaction_out = @transaction
                in_transaction_out.update(
                  quality_check_validated: original_transaction.quality_check_validated
                )
              end
            elsif original_type == 'out'
              @transaction.update(quality_check_validated: validated, next_quality_check_date: next_date)
            end
            return redirect_to new_quality_control_warehouse_transactions_path(warehouse_id: @warehouse, product_id: @transaction.product_id, transaction_id: @transaction.id), notice: t('.created')
          end

          if @transaction.batch&.batch_group
            redirect_to @transaction.batch.batch_group, notice: t('.created')
          elsif params[:source] == 'product_transaction' && @transaction.product.present?
            redirect_to products_navigator_path(@transaction.product)
          else
            redirect_to warehouse_path(@warehouse), notice: t('.created')
          end
        else
          @products = if params[:product_id].present?
                        Product.where(id: params[:product_id])
                      elsif params[:type] == 'in'
                        Product.all
                      else
                        @warehouse.products
                      end

          @orders = Order.where(step: %w[stocked production pending delivered]).includes(:customer)
          @product = Product.find(params[:product_id]) if params[:product_id].present?
          @warehouse_batches = if params[:allow_rejected_batch_transactions] && params[:batch_id] && params[:transaction_id]
                                 Batch.includes(:product, :supplier, transactions: :warehouse).where(id: params[:batch_id])
                               else
                                 Batch.includes(:product, :supplier, transactions: :warehouse).joins(:transactions).where(transactions: { warehouse_id: @warehouse.id, transaction_type: :in }).available
                               end
          @warehouse_batches = @warehouse_batches.where(product_id: params[:product_id]) if params[:product_id].present?
          params[:product_id] = @transaction.product_id
          @transaction_type = @transaction.transaction_type
          if params[:batch_id]

            @batch = Batch.find_by(id: params[:batch_id])
            @selected_batch = @batch&.id
            @selected_batch_product = @batch&.product
            @warehouse_batches = @warehouse_batches.where(product_id: @batch&.product)
          end

          render :new_in_place
        end
      end
    end

    def edit
      @products = Product.all
      @batches = Batch.available
      @warehouse_batches = Batch.includes(:product, :supplier, transactions: :warehouse).joins(:transactions).where(transactions: { warehouse_id: @warehouse.id, transaction_type: :in }).available
    end

    def update
      transaction_type = @transaction.transaction_type
      if @transaction.update(transaction_params.merge(transaction_type: transaction_type))
        if @transaction.batch
          batch = @transaction.batch
          batch.update_column(:product_id, @transaction.product.id)
          batch.update(batch_params)
          batch_quantity = batch.transactions.where(transaction_type: :in).sum(:quantity) - batch.transactions.where(transaction_type: :out).sum(:quantity)
          batch.update_column(:quantity, batch_quantity)
        end
        return redirect_to @transaction.delivery_note if @transaction.delivery_note

        redirect_to(params[:return_to].presence || @warehouse, notice: t('.notice'))

      else
        @products = Product.all
        @batches = Batch.available.includes(:product, :supplier, transactions: :warehouse)
        render 'edit', alert: t('.alert')
      end
    end

    def quality_report
      @transaction = Transaction.find(params[:id])
      @warehouse = params[:warehouse_id].present? ? Warehouse.find(params[:warehouse_id]) : @transaction.warehouse
      @batch = @transaction.batch

      render template: 'backend/transactions/quality_report'
    end

    def update_quality_status
      @transaction = Transaction.find(params[:id])

      if @transaction.update(transaction_params)
        redirect_to new_quality_control_warehouse_transactions_path(
          warehouse_id: @transaction.warehouse_id,
          product_id: @transaction.product_id,
          transaction_id: @transaction.id
        ), notice: t('.updated_successfully')
      else
        redirect_back fallback_location: transaction_path(@transaction), alert: t('.update_failed')
      end
    end

    def destroy
      return redirect_to warehouse_transactions_path(@warehouse), alert: t('.not_admin') unless user_has_role_stock_admin?

      if @transaction.destroy
        return redirect_to params[:back_url], notice: t('.notice') if params[:back_url]

        redirect_back(fallback_location: warehouse_transactions_path(@warehouse), notice: t('.notice'))
      else
        return redirect_to params[:back_url], alert: @transaction.errors.full_messages.join(', ') if params[:back_url]

        redirect_back(fallback_location: warehouse_transactions_path(@warehouse), alert: @transaction.errors.full_messages.join(', '))
      end
    end

    private

    def decorate_transaction
      @transaction = CustomPropertyDecorator.new(@transaction)
    end

    def validate_transaction_quality_check(_transaction)
      QualityCheck.where(checkable: @transaction, assigned: false).update_all(assigned: true)
    end

    def custom_properties
      CustomProperty.where(related_model: 'Transaction').pluck(:internal_name)
    end

    def transaction_params
      params.require(:transaction).permit(:id, :product_id, :user_id, :quantity, :transaction_type, :note, :order_id, :date, :batch_sync_link, :batch_id, :transactorable_id, :allow_rejected_batch_transactions, :next_quality_check_date, :quality_check_validated, *custom_properties, :transactorable_type, batch_attributes: %i[id number supplier_id unit_price expiration_date production_date product_id batch_group_id])
    end

    def batch_params
      params.require(:transaction).fetch(:batch_attributes, {}).permit(
        :id, :number, :supplier_id, :expiration_date,
        :unit_price, :production_date, :product_id, :batch_group_id, :next_quality_check_date, :quality_check_validated,
        *batch_custom_properties
      )
    end

    def quality_check_params
      params.require(:quality_check).permit(:note, :value, :conform, :product_id, :quality_defect_id, :user_id, :operation_id, :checkable_type, :checkable_id, :control_type)
    end

    def find_transaction
      @transaction = Transaction.find(params[:id])
    end

    def find_transactorable
      @klass = transaction_params[:transactorable_type].capitalize.constantize
      @transactorable = @klass.find(transaction_params[:transactorable_id])
    end

    def set_transaction_data
      @order_id = params[:order_id] if params[:order_id]
      @transaction_type = params[:type] if params[:type]
      @warehouse = Warehouse.find(params[:warehouse_id]) if params[:warehouse_id]
      @product = Product.find(params[:product_id]) if params[:product_id].present?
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

    def update_destination_warehouse
      destination_warehouse = Warehouse.find(params[:destination_warehouse_id])
      destination_warehouse.products << @transaction.product unless destination_warehouse.products.include?(@transaction.product)
      destination_warehouse.transactions.create(
        product: @transaction.product,
        quantity: @transaction.quantity,
        transaction_type: 'in',
        # transactorable_type: @transaction.transactorable_type,
        # transactorable_id: @transaction.transactorable_id,
        transactorable: @transaction.transactorable,
        date: @transaction.date,
        order_id: @transaction.order_id,
        note: @transaction.note,
        batch_id: @transaction.batch_id
      )
    end

    def process_multiple_quality_checks
      quantity = params[:quality_check][:quantity].to_i
      quantity.times do
        @quality_check = QualityCheck.new(quality_check_params)
        set_conform_status
        @quality_check.dateTime = Time.zone.now
        @quality_check.save
      end
    end

    def process_single_quality_check
      @quality_check = QualityCheck.new(quality_check_params)
      set_conform_status
      @quality_check.dateTime = Time.zone.now
      @quality_check.save
    end

    def set_conform_status
      if params[:conform_button]
        @quality_check.conform = true
      elsif params[:nonconform_button]
        @quality_check.conform = false
      end
    end

    def decorate_batch
      @batch = CustomPropertyDecorator.new(@transaction.batch)
    end

    def batch_custom_properties
      CustomProperty.where(related_model: 'Batch').pluck(:internal_name)
    end

    def set_quality_check_report_data
      @transaction = Transaction.find(params[:transaction_id])
      @quality_check = QualityCheck.where(checkable: @transaction, assigned: true, control_type: '0').order(created_at: :desc).paginate(page: params[:page], per_page: 50)
      @operation = Operation.find_by(product_id: @transaction.product_id, operation_type: 'quality_control')
      return if params[:defect_id].blank?

      @selected_defect = QualityDefect.find(params[:defect_id])
      @operation_quality_control = OperationQualityControl.find_by(operation_id: @operation, quality_defect_id: params[:defect_id])
      @quality_checks_value_type_chart = QualityCheck.where(assigned: true, checkable: @transaction, control_type: '0').where.not(value: nil)
      @quality_checks_conformity_type_chart = QualityCheck.where(assigned: true, checkable: @transaction, control_type: '0').group(:conform).count.transform_keys { |k| k ? 'Conforme' : 'Non-Conforme' }

      @min_value = @operation_quality_control&.v_min
      @max_value = @operation_quality_control&.v_max
      if @min_value && @max_value
        @conform_values_count = @quality_checks_value_type_chart.where(value: @min_value..@max_value).count
        @non_conform_values_count = @quality_checks_value_type_chart.size - @conform_values_count
      else
        @conform_values_count = @non_conform_values_count = 0
      end
    end
  end
end
