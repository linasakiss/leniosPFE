module Ordering
  class OrdersController < OrderingController
    before_action :set_order, except: %w[index new create board new_internal]
    def index
      @customers = Customer.all
      @orders = Order.external.includes(:customer).filtred_params(params).order(duedate: :asc)
      @customer = Customer.find params['customer'] if params['customer']
    end

    def board
      @orders = Order.external.includes({ workorders: :product }, :customer, :productions).order(duedate: :asc)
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
        redirect_to production_board_path, notice: 'Commande interne a été ajouté avec succèss' if @order.internal
      else
        @products = Product.where(is_final_product: true) unless @order.internal
        @products = Product.all if @order.internal
        render :new, alert: t('users.sessions.order_alert')
      end
    end

    def edit
      @products = Product.where(is_final_product: true)
    end

    def update
      if @order.update(order_params)
        redirect_to orders_path, notice: t('users.sessions.order_notice4')
      else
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
    end

    def set_to_pending
      @order.pending!
    end

    def set_to_stocked
      @order.stocked!
    end

    def set_to_delivered
      @order.delivered!
    end

    def set_to_archived
      @order.archived!
    end

    private

    def order_params
      params.require(:order).permit(:customer_id, :duedate, :note, :internal, workorders_attributes: %i[id product_id quantity _destroy internal])
    end

    def set_order
      @order = Order.find(params[:id])
    end
  end
end
