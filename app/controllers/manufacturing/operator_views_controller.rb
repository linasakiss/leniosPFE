module Manufacturing
  class OperatorViewsController < ManufacturingController
    before_action :check_access, :set_machine
    before_action :set_workorder, except: %i[show add_production]
  
    def show; end

    def new_production
      @production = Production.new
      @origin_path = params[:origin_path]
      @users = User.with_any_role(:production, :production_admin)
      @workorder.product.final_product_associations.where(wastable: true).each { |association| @production.wastes << Waste.new(product: association.component, quantity: 0) }
    end

    def add_production
      production = Production.new(production_params)
      if production.save
        wo = Workorder.find(production_params[:workorder_id])
        wo.update(machine: nil) if wo.produced >= wo.quantity
        wo.update_column(:user_id, nil)
        wo.completed! if wo.complete?
        redirect_to operator_view_path(@machine), notice: t('.success')
      else
        redirect_to operator_view_path(@machine), alert: production.errors.full_messages.join(' | ')
      end
    end

    def to_production
      @workorder.production!
      redirect_to operator_view_path
    end

    def to_pending
      @workorder.pending!
      redirect_to operator_view_path
    end

    private 

    def check_access
      return redirect_to production_board_path, alert: 'Permission Denied !' unless @current_company.manufacturing_operator_view_feature
    end

    def set_machine
      @machine = Machine.find(params[:machine_id])
    end

    def set_workorder
      @workorder = @machine.workorders.find(params[:workorder_id])
    end

    def production_params
      params.require(:production).permit(:machine_id,
                                         :user_id,
                                         :order_id,
                                         :product_id,
                                         :workorder_id,
                                         :quantity,
                                         :defective_quantity,
                                         :number,
                                         :date,
                                         wastes_attributes: [:product_id, :quantity, :unit]
                                        ).merge(
                                          duration: Production.parse_duration_to_float(params[:duration_hours].to_f, params[:duration_minutes].to_f),
                                          labor_time: Production.parse_duration_to_float(params[:labor_time_hours].to_f, params[:labor_time_minutes].to_f)
                                        )
    end
  end
end