module Manufacturing
  class ApsController < ManufacturingController
    include ActionView::RecordIdentifier

    before_action :set_workorder, except: %i[board machine_lane mrp]

    def board
      displayed_steps = @current_company.production_display_pending_orders_in_production_board ? %w[pending production] : %w[production]
      workorders = Workorder.includes({ order: :customer }, :user, :product).where(machine_id: nil)
      @open_workorders = workorders.where(orders: { step: displayed_steps }, parent_uuid: nil).order('orders.duedate').reject(&:complete?)
      @machines = Machine.undeleted_machine.includes(workorders: [{ order: :customer }, :user, :product]).order(:sort).all
      @users = User.undeleted_user.with_any_role(:production, :production_admin)
    end

    def update
      respond_to do |format|
        format.html do
          if workorder_params[:machine_id].blank?
            redirect_to board_aps_path, alert: t('.select_machine_to_start_production')
          else
            @workorder.update(workorder_params)
            redirect_to board_aps_path(anchor: dom_id(@workorder.machine))
          end
        end
        format.js do
          @workorder.update(workorder_params)
        end
      end
    end

    def set_workorder_to_waiting
      return redirect_to board_aps_path(anchor: dom_id(@workorder)) unless @workorder.machine

      if @workorder.production?
        @workorder.stopping!
      else
        @workorder.to_pending!
      end
      redirect_to board_aps_path(anchor: dom_id(@workorder))
    end

    def machine_lane
      @machine = Machine.undeleted_machine.includes(:workorders).find(params[:id])

      render partial: 'machine_lane'
    end

    def mrp
      @workorders = Workorder.includes(:order).where(id: params[:workorder_ids]).order('orders.duedate ASC')
      @workorders_mrp = @workorders.mrp
      @global_mrp = @workorders.global_mrp
    end

    private

    def set_workorder
      @workorder = Workorder.includes(:order, product: :final_product_associations).find(params[:id])
    end

    def workorder_params
      params.require(:workorder).permit(:machine_id, :user_id, :quantity, :product_id, :internal, :order_id, :defective_quantity, :parent_uuid, :planned_start_datetime, :planned_finish_datetime, :planned_quantity)
    end
  end
end
