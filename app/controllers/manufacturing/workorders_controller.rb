module Manufacturing
  class WorkordersController < ManufacturingController
    before_action :set_workorder, only: [:update, :set_workorder_to_waiting, :show, :duplicate]

    def production_board
      workorders = @current_company.workorders.includes(:order).where(orders: { step: ['production', 'pending'] }, machine_id: nil).order('orders.duedate')
      @open_workorders = workorders.reject(&:complete?)
      @closed_workorders = workorders.where(machine: nil).reject(&:open?)
    end

    def update
      @workorder.update(workorder_params)
      redirect_to production_board_path
    end

    def add_production
      @current_company.productions.create(production_params)

      @current_company.workorders.find(params[:workorder_id]).update(machine: nil)
      redirect_to production_board_path
    end

    def set_workorder_to_waiting
      @workorder.update(machine: nil)
      redirect_to production_board_path
    end

    def duplicate
      order = @workorder.order
      order.transaction do
        new_workorder = order.workorders.create(@workorder.attributes.slice!('id', 'machine_id', 'quantity').merge(quantity: workorder_params[:quantity]))
        rest = @workorder.quantity - new_workorder.quantity
        @workorder.update(quantity: rest)
      end
      redirect_to production_board_path
    end

    def show; end

    private

    def set_workorder
      @workorder = @current_company.workorders.find(params[:id])
    end

    def workorder_params
      params.require(:workorder).permit(:machine_id, :user_id, :quantity)
    end

    def production_params
      params.require(:production).permit(:machine_id, :user_id, :product_id, :order_id, :quantity, :duration)
    end
  end
end
