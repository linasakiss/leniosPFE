module QualityManagment
  class QualityControlController < QualityManagmentController
    before_action :set_quality_defect, only: %i[quality_check_report_workorder quality_check_report_transaction]
    before_action :set_operation_quality_control, only: %i[quality_check_report_workorder quality_check_report_transaction]

    def qc_production
      @machines = Machine.undeleted_machine.order(name: :asc).all
      render 'qc_production'
    end

    def qc_stock
      @warehouses = Warehouse.undeleted_warehouse.filtred_params(params).order(id: :asc)
      render 'qc_stock'
    end

    def next_quality_checks
      @transactions = Transaction.includes(:product, :batch, :warehouse, :transactorable).where.not(next_quality_check_date: nil)

      if params[:months].present?
        months = Array(params[:months]).map(&:to_i).select { |m| m.between?(1, 12) }
        @transactions = @transactions.where('EXTRACT(MONTH FROM next_quality_check_date) IN (?)', months)
      end

      @transactions = @transactions.where.not('(next_quality_check_date < :today AND quality_check_validated IS NOT NULL) OR next_quality_check_date IS NULL', today: Time.zone.today)
      @transactions = @transactions.order(:next_quality_check_date)

      @transaction_info = {}
      @transactions.each do |tx|
        user = tx.transactorable_type == 'User' ? tx.transactorable : nil
        @transaction_info[tx.id] = {
          user: user,
          warehouse: tx.warehouse
        }
      end
    end

    def workorder_quality_check_report_product
      @products = load_products('Workorder', control_type: '1', assigned: true)
      @selected_product = Product.find_by(id: params[:selected_product_id])
      @product_workorder_by_quality_checks = fetch_quality_checks('Workorder', @selected_product)
    end

    def quality_check_report_workorder
      @workorder = fetch_entity_with_checks(Workorder, params[:selected_workorder_id])
      @quality_defect_details_by_workorder = generate_quality_defect_details(@workorder)

      if @quality_defect&.quality_defect_type == 'value'
        v_min = @operation_quality_control&.v_min
        v_max = @operation_quality_control&.v_max

        @chart_data_2 = @workorder.quality_checks.where(quality_defect_id: @quality_defect.id, control_type: '1', assigned: true).map do |check|
          {
            date: check.dateTime.strftime('%Y-%m-%d %H:%M:%S'), # Date pour l'axe des x
            value: check.value.to_f, # Valeur pour le défaut
            v_min: v_min,
            v_max: v_max
          }
        end
      end

      return unless @quality_defect

      selected_defect_details = @quality_defect_details_by_workorder.find do |detail|
        detail[:name] == @quality_defect.name
      end

      return unless selected_defect_details

      @chart_data = {
        'Conformes' => selected_defect_details[:conform_count],
        'Non conformes' => selected_defect_details[:no_conform_count]
      }

      @selected_defect_chart_data = [
        { name: 'Conforme', data: { @quality_defect.name => selected_defect_details[:conform_rate] } },
        { name: 'Non-Conforme', data: { @quality_defect.name => selected_defect_details[:no_conform_rate] } }
      ]
    end

    def transaction_quality_check_report_product
      @products = load_products('Transaction', control_type: '1', assigned: true)
      @selected_product = Product.find_by(id: params[:selected_product_id])
      @product_transaction_by_quality_checks = fetch_quality_checks('Transaction', @selected_product)
    end

    def quality_check_report_transaction
      @transaction = fetch_entity_with_checks(Transaction, params[:selected_transaction_id])
      @quality_defect_details_by_transaction = generate_quality_defect_details(@transaction)

      if @quality_defect&.quality_defect_type == 'value'
        v_min = @operation_quality_control&.v_min
        v_max = @operation_quality_control&.v_max

        @chart_data_2 = @transaction.quality_checks.where(quality_defect_id: @quality_defect.id, control_type: '1', assigned: true).map do |check|
          {
            date: check.dateTime.strftime('%Y-%m-%d %H:%M:%S'), # Date pour l'axe des x
            value: check.value.to_f, # Valeur pour le défaut
            v_min: v_min,
            v_max: v_max
          }
        end
      end

      return unless @quality_defect

      selected_defect_details = @quality_defect_details_by_transaction.find do |detail|
        detail[:name] == @quality_defect.name
      end

      return unless selected_defect_details

      @chart_data = {
        'Conformes' => selected_defect_details[:conform_count],
        'Non conformes' => selected_defect_details[:no_conform_count]
      }

      @selected_defect_chart_data = [
        { name: 'Conforme', data: { @quality_defect.name => selected_defect_details[:conform_rate] } },
        { name: 'Non-Conforme', data: { @quality_defect.name => selected_defect_details[:no_conform_rate] } }
      ]
    end

    def load_products(checkable_type, control_type: nil, assigned: nil)
      filters = { checkable_type: checkable_type, control_type: control_type, assigned: assigned }.compact
      product_ids = QualityCheck.where(filters).distinct.pluck(:product_id)
      Product.where(id: product_ids)
    end

    def calculate_rate(part, total)
      total.positive? ? (part.to_f * 100 / total.to_f).round(2) : 0
    end

    def machine_details
      @machine = Machine.find(params[:machine_id])
      @machine_workorders = Workorder.where(machine_id: @machine.id)
      @op_qualities_by_workorder = {}
      @users = current_user.has_role?(:administrator) ? User.undeleted_user.production_operators : [current_user]
      @machine_workorders.each do |work|
        step_zero_operation = work.product.operations.where(operation_type: 'quality_control', step: 0).last
        if step_zero_operation
          @op_qualities_by_workorder[work.id] = step_zero_operation.operation_quality_controls
        else
          work.product.operations.where(operation_type: 'quality_control').each do |operation_quality|
            if operation_quality.production_operation_id == work.current_operation_id && !operation_quality.production_operation_id.nil?
              @op_qualities_by_workorder[work.id] = operation_quality.operation_quality_controls
            end
          end
        end
      end
      @value_count_auto_control = QualityCheck.where(note: nil, assigned: false, control_type: '1')
      @conforming_count_auto_control = QualityCheck.where(conform: true, assigned: false, control_type: '1')
      @non_conforming_count_auto_control = QualityCheck.where(conform: false, assigned: false, control_type: '1')
    end

    # #**** Production Quality Controller ****##

    def quality_check_report
      @quality_defect = QualityDefect.find(params[:quality_defect].to_i)
      @operation_quality_control = OperationQualityControl.find_by(operation_id: params[:operation_id], quality_defect_id: @quality_defect)
      @product_name = Workorder.find(params[:checkable]).product.name
      @report_quality_check = QualityCheck.where(machine_id: params[:machine], checkable: params[:checkable], quality_defect_id: params[:quality_defect], control_type: '1').order(created_at: :desc).paginate(page: params[:page], per_page: 50)
    end

    def create_quality
      if params[:quality_check][:quantity].present?
        process_multiple_quality_checks
      else
        process_single_quality_check
      end
      redirect_to quality_details_machine_details_path(params[:machine_id].to_i)
    end

    def new_quality_control
      return unless params[:name] == 'assigned_button'

      Workorder.find(params[:workorder_id]).quality_checks.where(assigned: false, control_type: '1').update_all(assigned: true)
      redirect_to quality_details_machine_details_path(params[:machine_id].to_i)
    end

    # #**** Stock Quality Controller ****##

    def stock_quality_check_report
      @quality_defect = QualityDefect.find(params[:quality_defect_id])
      @operation = Operation.find_by(product_id: params[:product_id], operation_type: 'quality_control')
      @operation_quality_control = OperationQualityControl.find_by(operation_id: @operation, quality_defect_id: @quality_defect)
      @report_quality_check = QualityCheck.where(quality_defect_id: params[:quality_defect_id], checkable_type: 'Transaction', control_type: '1', checkable_id: params[:checkable_id], assigned: false).order(created_at: :desc).paginate(page: params[:page], per_page: 50)
    end

    def stock_create_quality
      if params[:quality_check][:quantity].present?
        process_multiple_quality_checks
      else
        process_single_quality_check
      end
      redirect_to action: :stock_new_quality_control, product_id: params[:product_id], transaction_id: params[:transaction_id], warehouse_id: params[:warehouse].to_i
    end

    def update_quality_status
      @transaction = Transaction.find(params[:id])

      if @transaction.update(transaction_params)
        redirect_to stock_quality_warehouse_details_path(
          warehouse_id: @transaction.warehouse_id,
          product_id: @transaction.product_id,
          transaction_id: @transaction.id
        ), notice: t('.updated_successfully')
      else
        redirect_back fallback_location: quality_report_warehouse_transaction_path(@transaction),
                      alert: t('.update_failed')
      end
    end

    def stock_new_quality_control
      path = params[:warehouse_id] ? params[:warehouse_id].to_i : params[:warehouse].to_i
      @warehouse = Warehouse.undeleted_warehouse.find(path)
      if params[:product_id]
        @product = Product.find([params[:product_id]])
      end
      @products = Product.all

      @transactions = Transaction.where(product_id: params[:product_id], warehouse_id: @warehouse.id).includes(:batch)
      @transactions = Transaction.filter_by_batch(@transactions)
      if params[:checkable].present?
        @transaction = Transaction.find(params[:checkable])
      elsif params[:transaction_id].present?
        @transaction = Transaction.find(params[:transaction_id])
      end

      @batch = @transaction&.batch
      Operation.where(product_id: @product, operation_type: 'quality_control').each do |op|
        @op_quality = op.operation_quality_controls
      end
      return unless params[:name] == 'assigned_button'

      QualityCheck.where(checkable: @transaction, assigned: false).update_all(assigned: true)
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

    def quality_check_params
      params.require(:quality_check).permit(:note, :value, :conform, :machine_id, :product_id, :quality_defect_id, :user_id, :operation_id, :checkable_type, :checkable_id, :control_type)
    end

    private

    def transaction_params
      params.require(:transaction).permit(:next_quality_check_date, :quality_check_validated)
    end

    def set_quality_defect
      @quality_defect = QualityDefect.find_by(name: params[:quality_defect_name] || params[:selected_quality_defect])
    end

    def set_operation_quality_control
      @operation_quality_control = OperationQualityControl.find_by(quality_defect_id: @quality_defect&.id)
    end

    def fetch_quality_checks(checkable_type, product)
      checkable_type.constantize.includes(:quality_checks).where(
        quality_checks: {
          product_id: product,
          checkable_type: checkable_type,
          control_type: '1',
          assigned: true
        }
      ).distinct
    end

    def fetch_entity_with_checks(entity_class, entity_id)
      entity_class.includes(:quality_checks).where(quality_checks: { control_type: '1', checkable_type: entity_class.name, assigned: true }).find_by(id: entity_id)
    end

    def generate_quality_defect_details(entity)
      return [] unless entity

      v_min = @operation_quality_control&.v_min
      v_max = @operation_quality_control&.v_max

      entity.quality_checks.group_by { |qc| qc.quality_defect.name }.map do |name, checks|
        defect_type = checks.first.quality_defect&.quality_defect_type

        total_defect_check = checks.size
        conform_count = 0
        no_conform_count = 0

        checks.each do |check|
          if defect_type == 'conformity'
            check.conform ? conform_count += 1 : no_conform_count += 1
          elsif v_min && v_max
            v_min <= check.value && check.value <= v_max ? conform_count += 1 : no_conform_count += 1
          else
            no_conform_count += 1
          end
        end

        {
          name: name,
          defect_type: defect_type,
          total_defect_check: total_defect_check,
          conform_count: conform_count,
          no_conform_count: no_conform_count,
          conform_rate: calculate_rate(conform_count, total_defect_check),
          no_conform_rate: calculate_rate(no_conform_count, total_defect_check)
        }
      end
    end
  end
end
