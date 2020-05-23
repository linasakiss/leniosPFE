module PortalCore
  module Frontend
    class CartController < PortalFrontendController
      before_action :find_supplier_company, :find_portal, :permit_user_access, :check_foreign_portal_ownership, :find_order, :check_order_status

      def add_to_cart
        @portal_product = @portal.portal_products.find(portal_order_item_params[:portal_product_id])
        @portal_order.portal_order_items.new(portal_order_item_params)
        if @portal_order.save
          flash[:alert] = nil
          flash[:notice] = t('.notice')
        else
          flash[:alert] = t('.alert')
        end
      end

      def remove_from_cart
        @portal_order.portal_order_items.find(params[:portal_order_item_id]).destroy
      end

      def submit_order
        return redirect_to portal_frontend_path, alert: t('.duedate_alert') \
          if duedate_validation

        @portal_order.submit!(portal_order_params.merge(user_uuid: current_user.uuid))
        redirect_to board_purchase_orders_path, notice: t('.notice')
      end

      # def show
      # end

      private

      def duedate_validation
        return true if portal_order_params[:duedate].blank?
        return true if Date.parse(portal_order_params[:duedate]) < Time.zone.today + @portal.minimum_delivery_days.days

        false
      end

      def check_foreign_portal_ownership
        return head :no_content unless @current_company.foreign_portals.pluck(:uuid).include?(@portal&.uuid)
      end

      def check_order_status
        return redirect_to portal_frontend_path, alert: 'This Order is already confirmed and can\'t be edited' \
          unless %w[cart draft submitted].include? @portal_order.status
      end

      def find_supplier_company
        @supplier_company = Company.find_by(subdomain: params[:supplier_subdomain])
      end

      def find_portal
        @portal = @current_company.foreign_portals.find_by(supplier: @supplier_company)
      end

      def find_order
        return @portal_order = @portal.portal_orders.find_by(uuid: params[:uuid]) if params[:uuid]
        return @portal_order = @portal.portal_orders.cart.last if @portal.portal_orders.cart.any?

        @portal_order = @portal.portal_orders.new
      end

      def portal_order_item_params
        params.require(:portal_order_item).permit(:product_uuid, :portal_product_id, :quantity)
      end

      def portal_order_params
        params.require(:portal_order).permit(:duedate, :note)
      end
    end
  end
end
