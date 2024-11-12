module QualityManagment
  class QualityControlController < QualityManagmentController
    def qc_production
      @machines = Machine.undeleted_machine.order(name: :asc).all
      render 'qc_production'
    end

    def qc_stock
      @warehouses = Warehouse.undeleted_warehouse.where(parent_id: nil).filtred_params(params).order(id: :asc)
      render 'qc_stock'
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

    def stock_new_quality_control
      path = params[:warehouse_id] ? params[:warehouse_id].to_i : params[:warehouse].to_i
      @warehouse = Warehouse.undeleted_warehouse.find(path)
      if params[:product_id]
        @product = Product.find([params[:product_id]])
      end
      @products = Product.all
      @transactions = Transaction.where(product_id: params[:product_id], warehouse_id: @warehouse)
      @transaction = Transaction.find(params[:checkable]) if params[:checkable].present?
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
  end
end
