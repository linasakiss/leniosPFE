module Ordering
  class OrdersController < OrderingController
    extend AsyncView::Action

    before_action :set_order, except: %w[index new create board new_internal pending_orders production_orders delivered_orders]

    before_action :decorate_order, only: %i[show edit update]

    async_action :pending_orders do
      @pending_orders = Order.external.includes({ workorders: :product }, :customer, :productions).order(sort: :asc, duedate: :asc).where(step: 'pending')
    end

    async_action :production_orders do
      @production_orders = Order.external.includes({ workorders: :product }, :customer, :productions).order(sort: :asc).where(step: 'production')
    end

    async_action :delivered_orders do
      @delivered_orders = Order.external.includes({ workorders: :product }, :customer, :productions).order(sort: :asc).where(step: 'delivered')
    end

    def index
      @customers = Customer.all
      @orders = Order.external.includes(:customer).filtred_params(params).order(id: :desc).paginate(page: params[:page], per_page: 100)
      @customer = Customer.find(params['customer']) if params['customer'].present?
    end

    def board
      @stock_orders = Order.external.includes({ workorders: :product }, :customer, :productions).order(sort: :asc).where(step: 'stocked')
    end

    def show
      @order.copy_clean_workorders_in_demand_line_items!
      @productions = @order.productions.includes(:product, :user, :machine, order: :customer)
      @downtimes = Downtime.includes(:workorders).where(workorders: { id: @order.workorder_ids })
      @productions = Production.where(workorder_id: @order.workorders.external.map(&:id)) unless @productions.any?
      @transactions = @order.transactions.ordred.includes(:product, :user, :order, :delivery_note, :warehouse).where(transaction_type: 1, products: { is_final_product: true })
      @receptions = @order.transactions.ordred.includes(:product, :user, :warehouse).where(transaction_type: 0, products: { is_component: true })
      @comment = Comment.new(order_id: @order.id)
    end

    def new
      @order = CustomPropertyDecorator.new(Order.new)
      @workorders = @order.workorders.new
      @products = Product.includes(:prices).where('is_final_product = ? OR is_semi_finished = ?', true, true)
    end

    def new_internal
      @order = CustomPropertyDecorator.new(Order.new(internal: true))
      @workorders = @order.workorders.new(internal: true)
      @products = Product.includes(:prices).where('is_final_product = ? OR is_semi_finished = ?', true, true)
    end

    def create
      @order = CustomPropertyDecorator.new(Order.new)
      @order.assign_attributes(order_params)
      if @order.save
        @order.update(ordered_by: current_user)
        if @order.internal
          redirect_to production_board_path, notice: t('.internal_create_notice')
        else
          redirect_to board_orders_path, notice: t('users.sessions.order_notice3')
        end
      else
        @products = Product.includes(:prices).where('is_final_product = ? OR is_semi_finished = ?', true, true) unless @order.internal
        @products = Product.includes(:prices).where('is_final_product = ? OR is_semi_finished = ?', true, true) if @order.internal
        render :new, alert: t('users.sessions.order_alert')
      end
    end

    def edit
      @order.copy_clean_workorders_in_demand_line_items!
      @products = Product.includes(:prices).where('is_final_product = ? OR is_semi_finished = ?', true, true)
      @workorders = @order.clean_workorders
    end

    def update
      if @order.update(order_params)
        redirect_to orders_path, notice: t('users.sessions.order_notice4')
      else
        @products = Product.includes(:prices).where('is_final_product = ? OR is_semi_finished = ?', true, true)
        render :new, alert: t('users.sessions.order_alert')
      end
    end

    def destroy
      if @order.destroy
        redirect_to board_orders_path, notice: t('users.sessions.order_notice5')
      else
        redirect_to board_orders_path, alert: "Erreur: #{@order.erros}"
      end
    end

    def set_to_production
      @order.production!
      handle_drag_and_drop
    end

    def set_to_pending
      @order.pending!
      handle_drag_and_drop
    end

    def set_to_stocked
      @order.stocked!
      handle_drag_and_drop
    end

    def set_to_delivered
      @order.delivered!
      handle_drag_and_drop
    end

    def set_to_archived
      @order.archived!
      handle_drag_and_drop
    end

    private

    def comment_params
      params.require(:comment).permit(:content)
    end

    def order_params
      params.require(:order).permit(:customer_id, :duedate, :note, :internal, *custom_properties, :user_geolocation, :delivery_geolocation, demand_line_items_attributes: %i[id product_id quantity _destroy unit_sell_price], workorders_attributes: %i[id product_id internal quantity _destroy])
    end

    def decorate_order
      @order = CustomPropertyDecorator.new(@order)
    end

    def custom_properties
      CustomProperty.where(related_model: 'Order').pluck(:internal_name)
    end

    def handle_drag_and_drop
      return head :ok if params['drag_and_drop']
    end

    def set_order
      @order = Order.includes(demand_line_items: :product).find(params[:id])
    end
  end
end
