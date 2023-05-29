module PortalCore
  module Backend
    class OrdersController < PortalBackendController
      before_action :set_portal, :set_portal_order

      def confirm
        @portal_order.confirm!
        @portal_order.send_confirmation_email
        redirect_to board_orders_path, notice: t('.notice')
      end

      def reject
        @portal_order.reject!
        @portal_order.send_rejection_email
        redirect_to board_orders_path, notice: t('.notice')
      end

      private

      def set_portal_order
        @portal_order = @portal.portal_orders.find_by(uuid: params[:uuid])
      end
    end
  end
end
