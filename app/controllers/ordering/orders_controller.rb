module Ordering
  class OrdersController < OrderingController
    before_action :set_order, except: %w[index new create]
    def index
      @orders = @current_company.orders.order(duedate: :asc)
    end

    def new
      @order = @current_company.orders.new
      @workorders = @order.workorders.new
      @products = @current_company.products.where(is_final_product: true)
    end

    def create
      # products = []
      # quantities = []
      @order = @current_company.orders.new(order_params)
      # order_params[:workorders_attributes].each do |workorder|
      #   product = @current_company.products.find_by(name: workorder[:product_name])
      #   return render :new, notice: "l'article choisi est introuvable, veuillez l'ajouter à votre liste d'articles dans Stock" unless product
      #   products << product
      #   quantities << workorder[:quantity]
      # end
      if @order.save
        # products.each_with_index { |p, i| @order.workorders.create(product: p, quantity: quantities[i]) }
        redirect_to orders_path, notice: 'Commande a été ajouté avec succèss'
      else
        @products = @current_company.products.where(is_final_product: true)
        render :new, alert: 'Un Problème est survenu!'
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

    private

    def order_params
      params.require(:order).permit(:customer_id, :duedate, :note, workorders_attributes: {})
    end

    def set_order
      @order = @current_company.orders.find(params[:id])
    end
  end
end
