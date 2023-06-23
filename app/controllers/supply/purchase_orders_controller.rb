module Supply
  class PurchaseOrdersController < SupplyController
    before_action :set_poral_purchase_order, :check_status, only: [:receive]
    before_action :find_supplier_company, :find_portal

    def board
      @draft_purchase_orders = @current_company.portal_purchase_orders.where(status: %w[draft cart]).reject { |po| po.portal_order_items.count.zero? }
      @submitted_purchase_orders = @current_company.portal_purchase_orders.where(status: ['submitted'])
      @confirmed_purchase_orders = @current_company.portal_purchase_orders.where(status: ['confirmed'])
      @received_purchase_orders = @current_company.portal_purchase_orders.where(status: ['received'])
      @comment = Comment.new
    end

    def show
      @portal_order = PortalOrder.find_by(uuid: params[:purchase_order_uuid])
      @comment = Comment.new
    end

    def set_foreign_portals
      @portals = @current_company.foreign_portals
     end

    def receive
      @portal_order.received!
      redirect_to board_purchase_orders_path, notice: t('.notice')
   end

    private

    def set_poral_purchase_order
      @portal_order = @current_company.portal_purchase_orders.find_by(uuid: params[:uuid])
    end

    def find_supplier_company
      @supplier_company = Company.find_by(subdomain: params[:supplier_subdomain])
    end

    def find_portal
      @portal = @current_company.foreign_portals.includes(:supplier, :customer).find_by(supplier: @supplier_company)
    end

    def check_status
      return redirect_to portals_path, alert: 'Forbidden' unless @portal_order.confirmed?
    end
  end
end
