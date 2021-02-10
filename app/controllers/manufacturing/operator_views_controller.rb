module Manufacturing
  class OperatorViewsController < ManufacturingController
    before_action :check_access, :set_machine
    before_action :set_workorder, except: %i[show]
  
    def show; end

    def new_production
      @production = Production.new
      @origin_path = params[:origin_path]
      
      @workorder.product.final_product_associations.where(wastable: true).each { |association| @production.wastes << Waste.new(product: association.component, quantity: 0) }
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
  end
end