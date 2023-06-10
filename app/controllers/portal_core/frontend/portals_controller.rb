require 'will_paginate/array'

module PortalCore
  module Frontend
    class PortalsController < PortalFrontendController
      before_action :find_supplier_company, :find_portal, :permit_user_access
      before_action :find_portal_product, except: %i[table_portals show add_to_cart]

      def table_portals
        invitation_accepted
        @portal_products = PortalProduct.all
        @portals = @current_company.portals.filtred_params(params[:search])
        @portal_products = @portal.portal_products.paginate(page: params[:page], per_page: 10)
        @portal_order = @portal.portal_orders.cart.last || @portal.portal_orders.new
      end

      def new_portal_order_item
        @portal_order = @portal.portal_orders.cart.last || @portal.portal_orders.new
        @portal_order_item = @portal_order.portal_order_items.new
      end

      def add_to_cart
        @portal_order = @portal.portal_orders.cart.last || @portal.portal_orders.new
        @portal_order.portal_order_items.new(portal_order_item_params)
        @portal_order.save

        respond_to do |format|
          format.turbo_stream do
            Turbo::StreamsChannel.broadcast_update_to(
              "#{@portal.supplier.subdomain}/table_portals/portal_order/#{@portal_order.id}",
              target: "cart-portal-#{@portal.id}",
              partial: 'portal_core/frontend/portals/cart',
              locals: { portal_order: @portal_order, portal: @portal }
            )
          end
        end
      end

      def submit_order_portal
        @portal_order.submit!(portal_order_params.merge(user_uuid: current_user.uuid))
        redirect_to board_purchase_orders_path, notice: t('.notice')
      end

      def show
        invitation_accepted
        @portal_order = @portal.portal_orders.cart.last || @portal.portal_orders.new
        @portal_products = @portal.portal_products_with_instances(params, @portal.supplier.subdomain).paginate(page: params[:page], per_page: 10)
      end

      private

      def find_supplier_company
        @supplier_company = Company.find_by(subdomain: params[:supplier_subdomain])
      end

      def find_portal
        @portal = @current_company.foreign_portals.includes(:supplier, :customer).find_by(supplier: @supplier_company)
        return redirect_to root_path, alert: 'Forbidden' if @portal.nil?
      end

      def find_portal_product
        @portal_product = PortalProduct.find(params[:id])
      end

      def portal_order_item_params
        params.require(:portal_order_item).permit(:product_uuid, :portal_product_id, :quantity)
      end

      def invitation_accepted
        portal_user = current_user.portal_users.find_by(portal: @portal)
        portal_user.accepted! if portal_user.invited?
      end
    end
  end
end
