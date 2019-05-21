module Ordering
  class OrdersController < OrderingController
    before_action :set_order, except: %w[index new create board]
    def index
      @customers = Customer.all
      @orders = Order.includes(:customer).filtred_params(params).order(duedate: :asc)
    end

    def board
      @orders = Order.includes({ workorders: :product }, :customer, :productions).order(duedate: :asc)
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

    def create
      @order = Order.new(order_params)

      if @order.save
        redirect_to board_orders_path, notice: 'Commande a été ajouté avec succèss'
      else
        @products = Product.where(is_final_product: true)
        render :new, alert: 'Un Problème est survenu!'
      end
    end

    def edit
      @products = Product.where(is_final_product: true)
    end

    def update
      if @order.update(order_params)
        redirect_to orders_path, notice: 'Commande a été modifier avec succèss'
      else
        render :new, alert: 'Un Problème est survenu!'
      end
    end

    def destroy
      if @order.destroy
        redirect_to board_orders_path, notice: 'La commande a été supprimer'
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
      params.require(:order).permit(:customer_id, :duedate, :note, workorders_attributes: [:id, :product_id,
    :quantity, :_destroy])
    end

    def set_order
      @order = Order.find(params[:id])
      # @order = Order.includes(:transactions, :productions, :workorders).find(params[:id])
      # @order = Order.includes(
      #   { workorders: :product },
      #   { productions: %i[product user order machine] },
      #   { transactions: %i[product order user warehouse] }
      # ).find(params[:id])
    end
  end
end
