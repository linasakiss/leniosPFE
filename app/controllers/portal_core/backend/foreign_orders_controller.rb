module PortalCore
  module Backend
    class ForeignOrdersController < PortalBackendController
      before_action :set_portal, :set_foreign_portal_order, :check_status

      def receive
        @portal_order.received!
        redirect_to board_purchase_orders_path, notice: t('.notice')
      end

      private

      def set_portal
        @portal = @current_company.foreign_portals.find_by(uuid: params[:portal_uuid])
        return redirect_to portals_path, alert: 'Forbidden' if @portal.nil?
      end

      def set_foreign_portal_order
        @portal_order = @portal.portal_orders.find_by(uuid: params[:uuid])
      end

      def check_status
        return redirect_to portals_path, alert: 'Forbidden' unless @portal_order.confirmed?
      end
    end
  end
end

