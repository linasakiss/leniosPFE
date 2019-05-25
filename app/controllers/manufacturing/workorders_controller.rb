module Manufacturing
  class WorkordersController < ManufacturingController
    before_action :set_workorder, only: [:update, :set_workorder_to_waiting, :show, :duplicate]

    def production_board
      workorders = Workorder.includes(:order, :machine, :user, :product).where(orders: { step: %w[production pending] }, machine_id: nil).order('orders.duedate')
      @open_workorders = workorders.external.reject(&:complete?)
      @open_internal_workorders = workorders.internal.reject(&:complete?)
      @closed_workorders = workorders.where(machine: nil).reject(&:open?)
      @machines = Machine.order(updated_at: :desc).all
      @users = User.all
    end

    def new
      @workorder = Workorder.new
    end

    def create
      Workorder.create(workorder_params)
      redirect_to production_board_path
    end

    def update
      @workorder.update(workorder_params)
      redirect_to production_board_path
    end

    def add_production
      Production.create(production_params)

      Workorder.find(params[:workorder_id]).update(machine: nil)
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

    def show
      @new_workorder = Workorder.new
    end

    private

    def set_workorder
      @workorder = Workorder.find(params[:id])
    end

    def workorder_params
      params.require(:workorder).permit(:machine_id, :user_id, :quantity, :product_id, :internal, :order_id)
    end

    def production_params
      params.require(:production).permit(:machine_id, :user_id, :product_id, :workorder_id, :quantity, :duration)
    end
  end
end
