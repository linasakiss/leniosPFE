module Supply
  class PurchaseOrdersController < SupplyController
    def board
      @received_orders = @current_company.portal_purchase_orders.where(status: ['received']).all
    end

    def received_orders
      @received_orders = @current_company.portal_purchase_orders.where(status: ['received']).all
      render layout: false
    end

    def set_foreign_portals
      @portals = @current_company.foreign_portals
   	end

  end
end
