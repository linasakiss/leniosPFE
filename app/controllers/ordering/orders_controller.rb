module Ordering
  class OrdersController < OrderingController
    before_action :set_order, except: %w[index new create board]
    def index
      @customers = @current_company.customers
      @customer = @current_company.customers.find params['customer'] if params['customer'].present?
      @orders = @current_company.orders.filtred_params(params).order(duedate: :asc)
    end

    def board
      @orders = @current_company.orders.includes(:workorders).order(duedate: :asc)
    end

    def show; end

    def new
      @order = @current_company.orders.new
      @workorders = @order.workorders.new
      @products = @current_company.products.where(is_final_product: true)
    end

    def create
      @order = @current_company.orders.new(order_params)
      @order.workorders.each { |wo| wo.company = @current_company }
      @products = @current_company.products.where(is_final_product: true)

      if @order.save
        redirect_to board_orders_path, notice: 'Commande a été ajouté avec succèss'
      else
        render :new, alert: 'Un Problème est survenu!'
      end
    end

    def edit
      @products = @current_company.products.where(is_final_product: true)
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
    :quantity, :company_id, :_destroy])
    end

    def set_order
      @order = @current_company.orders.find(params[:id])
    end
  end
end
