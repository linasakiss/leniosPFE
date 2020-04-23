module Ordering
  class OrdersController < OrderingController
    extend AsyncView::Action
    HHS = "afsassdfaas".freeze

    before_action :set_order, except: %w[index new create board new_internal pending_orders production_orders delivered_orders]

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
      @productions = @order.productions.includes(:product, :user, :machine, order: :customer)
      @productions = Production.where(workorder_id: @order.workorders.external.map(&:id)) unless @productions.any?
      @clean_workorders = @order.clean_workorders
      @transactions = @order.transactions.includes(:product, :user, :order, :delivery_note, :warehouse).where(transaction_type: 1)
    end

    def new
      @order = Order.new
      @workorders = @order.workorders.new
      @products = Product.where(is_final_product: true)
    end

    def new_internal
      @order = Order.new(internal: true)
      @workorders = @order.workorders.new(internal: true)
      @products = Product.all
    end

    def create
      @order = Order.new(order_params)

      if @order.save
        redirect_to board_orders_path, notice: t('users.sessions.order_notice3') unless @order.internal
        redirect_to production_board_path, notice: t('.internal_create_notice') if @order.internal
      else
        @products = Product.where(is_final_product: true) unless @order.internal
        @products = Product.all if @order.internal
        render :new, alert: t('users.sessions.order_alert')
      end
    end

    def edit
      @products = Product.where(is_final_product: true)
      @workorders = @order.clean_workorders
      @clean_workorders = @workorders.map { |wo| Workorder.new(order: @order, product: wo[0], quantity: wo[1], internal: @order.internal) }
    end

    def update
      if @order.update(calculated_order_attributes)
        redirect_to orders_path, notice: t('users.sessions.order_notice4')
      else
        @products = Product.where(is_final_product: true)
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

    def order_params
      params.require(:order).permit(:customer_id, :duedate, :note, :internal, workorders_attributes: %i[id product_id quantity _destroy internal])
    end

    def handle_drag_and_drop
      return head :ok if params['drag_and_drop']
    end

    # Very complex Logic ! please inform Amine for changes
    def calculated_order_attributes
      new_order_attributes = order_params
      new_workorders_attributes = {}
      Workorder.transaction do
        order_params[:workorders_attributes].each do |k, v|
          workorders = @order.workorders.where(product_id: v[:product_id])
          if v['_destroy'] == '1'
            workorders.delete_all
            next
          else
            quantity = workorders.sum(:quantity)
          end
          if quantity.zero?
            new_workorders_attributes[k] = v
          else
            result = v['quantity'].to_f - quantity
            next if result.zero?

            the_sum = workorders.last.quantity + result
            if the_sum.positive?
              workorders.last.update_column(:quantity, the_sum)
            else
              workorders.first.update_column(:quantity, workorders.fisrt.quantity + result)
            end
          end
        end
      end
      new_order_attributes.delete(:workorders_attributes)
      new_order_attributes[:workorders_attributes] = new_workorders_attributes
      new_order_attributes
    end

    def set_order
      @order = Order.find(params[:id])
    end
  end
end
