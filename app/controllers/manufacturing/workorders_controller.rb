module Manufacturing
  class WorkordersController < ManufacturingController
    before_action :set_workorder, only: %i[schedule_workorder create update set_workorder_to_waiting set_workorder_to_stopping show duplicate new_production_modal destroy]
    can_edit_on_the_spot is_allowed: :check_edit_workorder_quantity_access

    def production_board
      displayed_steps = @current_company.production_display_pending_orders_in_production_board ? %w[pending production] : %w[production]
      workorders = Workorder.includes({ order: :customer }, :machine, :user, product: [:components, { operations: { operations_machines: :machine } }]).where(machine_id: nil)
      @open_workorders = workorders.where(orders: { step: displayed_steps }).order('orders.duedate').external.reject(&:complete?)
      @open_internal_workorders = workorders.order('orders.duedate').internal.reject(&:complete?)
      @closed_workorders = workorders
                           .where(machine: nil)
                           .where('workorders.updated_at  >= ?', 2.weeks.ago)
                           .order(updated_at: :desc)
                           .reject(&:open?).first(15)
      @machines = Machine.includes(:downtimes, workorders: [{ order: :customer }, :machine, :user, { product: [:components, { operations: { operations_machines: :machine } }] }]).order(:sort).all
      @users = User.with_any_role(:production, :production_admin)
    end

    def machine
      @machine = Machine.find params[:id]

      render partial: 'machine'
    end

    def aps_board
      workorders = Workorder.includes({ order: :customer }, :machine, :user, :product).where(orders: { step: %w[production pending] }, machine_id: nil)
      @open_workorders = workorders.order('orders.duedate').external.reject(&:complete?)
      @open_internal_workorders = workorders.order('orders.duedate').internal.reject(&:complete?)
      @machines = Machine.includes({ workorders: %i[user order product productions] }).order(updated_at: :desc).all
      @users = User.with_any_role(:production, :production_admin)
    end

    def new
      @workorder = Workorder.new
    end

    def create
      Workorder.create(workorder_params)
      @new_workorder = Workorder.new
    end

    def schedule_workorder
      @new_workorder = Workorder.new
      @allocated_product = AllocatedProduct.new
    end

    def update
      respond_to do |format|
        format.html do
          if workorder_params[:machine_id].empty?
            redirect_to production_board_path, alert: t('.select_machine_to_start_production')
          else
            @workorder.update(workorder_params)
            redirect_to production_board_path
          end
        end
        format.js { @workorder.update(workorder_params) }
      end
    end

    def destroy
      if @workorder.internal && user_has_role_production_admin?
        @workorder.destroy
        redirect_to production_board_path, notice: t('.notice')
      else
        redirect_to production_board_path, alert: t('.alert')
      end
    end

    def add_production
      production = Production.new(production_params)
      if production.save
        production.workorder.update(machine: nil)
        production.workorder.complete? ? production.workorder.completed! : production.workorder.pending!

        return redirect_to params[:back_url], notice: t('.success') if params[:back_url].present?

        redirect_to production_board_path, notice: t('.success')
      else
        return redirect_to params[:back_url], alert: production.errors.full_messages.join(' | ') if params[:back_url].present?

        redirect_to production_board_path, alert: production.errors.full_messages.join(' | ')
      end
    end

    def new_production_modal
      @production = Production.new
      @origin_path = params[:origin_path]
      @users = User.with_any_role(:production, :production_admin)
      @workorder.product.final_product_associations.where('wastable = true OR scrapable = true').each { |association| @production.wastes << Waste.new(product: association.component, quantity: 0, unit: association.unit, wastable: association.wastable, scrapable: association.scrapable) }
      @workorder.product.final_product_associations.where(variable_consumption: true).each { |association| @production.consumed_articles << ConsumedArticle.new(product: association.component, quantity: 0, scrap_rate: 0, unit: association.unit, cost: 0) }
      # check this file
    end

    def set_workorder_to_waiting
      return redirect_to production_board_path unless @workorder.machine

      if @workorder.production?
        @workorder.stopping!
      else
        @workorder.to_pending!
      end
      redirect_to production_board_path
    end

    def duplicate
      order = @workorder.order
      order.transaction do
        new_workorder = order.workorders.create(@workorder.attributes.slice!('id', 'machine_id', 'quantity', 'uuid').merge(quantity: workorder_params[:quantity]))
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
      @workorder = Workorder.includes(:order, product: :final_product_associations).find(params[:id])
    end

    def workorder_params
      params.require(:workorder).permit(:machine_id, :user_id, :quantity, :product_id, :internal, :order_id, :defective_quantity, :parent_uuid)
    end

    def production_params
      params.require(:production).permit(
        :machine_id,
        :user_id,
        :order_id,
        :product_id,
        :workorder_id,
        :quantity,
        :weight,
        :defective_quantity,
        :number,
        :date,
        wastes_attributes: %i[product_id quantity unit scrap_quantity],
        consumed_articles_attributes: %i[product_id quantity unit]
      ).merge(
        duration: Production.parse_duration_to_float(params[:duration_hours].to_f, params[:duration_minutes].to_f),
        labor_time: Production.parse_duration_to_float(params[:labor_time_hours].to_f, params[:labor_time_minutes].to_f)
      )
    end

    def check_edit_workorder_quantity_access(object, _field)
      user_has_role_production_admin? && object.internal
    end
  end
end
