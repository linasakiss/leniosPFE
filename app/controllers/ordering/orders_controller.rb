module Ordering
  class OrdersController < OrderingController
    extend AsyncView::Action

    before_action :set_order, except: %i[index deleted_orders deleted_order new create board new_internal pending_orders production_orders delivered_orders]
    before_action :decorate_order, only: %i[show edit update]
    before_action :set_paper_trail_whodunnit

    def user_for_paper_trail
      current_user.email
    end

    def pending_orders
      @pending_orders = orders.includes(:customer, :productions, :portal_order, :ordered_by).order(sort: :asc, duedate: :asc).where(step: 'pending')
    end

    def production_orders
      @production_orders = orders.includes(:customer, :productions, :portal_order, :ordered_by).order(sort: :asc).where(step: 'production')
    end

    def delivered_orders
      @delivered_orders = orders.includes(:customer, :productions, :portal_order, :ordered_by).order(sort: :asc).where(step: 'delivered')
    end

    def index
      @customers = Customer.all
      @orders = orders.includes(:customer).filtred_params(params).order(id: :desc).paginate(page: params[:page], per_page: 100)
      @customer = Customer.find(params['customer']) if params['customer'].present?
    end

    def board
      @stock_orders = orders.includes(:customer, :productions, :portal_order, :ordered_by).order(sort: :asc).where(step: 'stocked')
    end

    def show
      @order.copy_clean_workorders_in_demand_line_items!
      @productions = @order.productions.includes(:product, :user, :machine, order: :customer)
      @downtimes = Downtime.normal_downtime.includes(:workorders).where(workorders: { id: @order.workorder_ids })
      @productions = Production.where(workorder_id: @order.workorders.external.map(&:id)) unless @productions.any?
      @transactions = @order.transactions.ordred.includes(:product, :user, :order, :delivery_note, :warehouse).where(transaction_type: 1, products: { is_final_product: true })
      @receptions = @order.transactions.ordred.includes(:product, :user, :warehouse).where(transaction_type: 0, products: { is_component: true })
      @line_item_stocked = @order.line_item_stocked
      @total_stocked = @order.total_stocked
    end

    def new
      @order = CustomPropertyDecorator.new(Order.new)
      @workorders = @order.workorders.new
      @products = Product.includes(:prices).where('is_final_product = ? OR is_semi_finished = ?', true, true)
      @users = User.undeleted_user.order_operators
      @customers = Customer.all
      @custom_properties = CustomProperty.where(related_model: 'Order')
    end

    def new_internal
      @order = CustomPropertyDecorator.new(Order.new(internal: true))
      @workorders = @order.workorders.new(internal: true)
      @products = Product.includes(:prices).where('is_final_product = ? OR is_semi_finished = ?', true, true)
      @path = new_internal_orders_path
    end

    def create
      @order = CustomPropertyDecorator.new(Order.new)
      @users = User.undeleted_user.order_operators

      @order.assign_attributes(order_params)

      product_ids = order_params[:demand_line_items_attributes]&.values&.map { |demand_line_items_attribute| demand_line_items_attribute[:product_id] }
      products_without_bom = Product.where(id: product_ids).reject(&:default_bom)

      if products_without_bom.any?
        product_names = products_without_bom.map(&:name).join(', ')
        @products = Product.includes(:prices).where('is_final_product = ? OR is_semi_finished = ?', true, true) # Ensure products are loaded
        flash[:alert] = t('manufacturing.workorders.create_internal_order.errors.missing_default_bom', products: product_names)
        render :new and return
      end

      if @order.save
        @order.update(ordered_by: current_user) unless current_user.has_role?(:administrator)
        redirect_to production_board_path, notice: t('.internal_create_notice') and return if @order.internal

        redirect_to board_orders_path, notice: t('users.sessions.order_notice3') and return
      else
        @products ||= Product.includes(:prices).where('is_final_product = ? OR is_semi_finished = ?', true, true) # Ensure products are loaded
        flash[:alert] = t('users.sessions.order_alert')
        render :new and return
      end
    end

    def edit
      @order.copy_clean_workorders_in_demand_line_items!
      @products = Product.includes(:prices).where('is_final_product = ? OR is_semi_finished = ?', true, true)
      @workorders = @order.clean_workorders
      @users = User.undeleted_user.order_operators
      @customers = Customer.all
      @custom_properties = CustomProperty.where(related_model: 'Order')
    end

    def update
      if @order.update(order_params)
        redirect_to orders_path, notice: t('users.sessions.order_notice4')
      else
        @users = User.undeleted_user.order_operators
        @customers = Customer.all
        @products = Product.includes(:prices).where('is_final_product = ? OR is_semi_finished = ?', true, true)
        render :edit, alert: t('users.sessions.order_alert')
      end
    end

    def history
      @versions = @order.versions.includes(:item).reverse
    end

    def deleted_orders
      @deleted_orders = PaperTrail::Version.where(item_type: 'Order', event: 'destroy')
      @portal_orders = @deleted_orders.map(&:reify)
    end

    def deleted_order
      version = PaperTrail::Version.find(params[:version_id])
      @portal_order = version.reify
      @versions = @portal_order.versions.includes(:item)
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
      params.require(:order).permit(:customer_id, :duedate, :note, :internal, *custom_properties, :user_geolocation, :delivery_geolocation, :ordered_by_id, :ordered_by_type, demand_line_items_attributes: %i[id product_id quantity _destroy unit_sell_price], workorders_attributes: %i[id product_id internal quantity _destroy])
    end

    def decorate_order
      @order = CustomPropertyDecorator.new(@order)
    end

    def orders
      @current_company.display_internal_orders == true ? Order : Order.external
    end

    def custom_properties
      CustomProperty.where(related_model: 'Order').pluck(:internal_name)
    end

    def handle_drag_and_drop
      return head :ok if params['drag_and_drop']
    end

    def set_order
      @order = Order.includes(:demand_line_items).find(params[:id])
    end
  end
end
