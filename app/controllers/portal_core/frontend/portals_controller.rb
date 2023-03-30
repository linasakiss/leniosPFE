module PortalCore
  module Frontend
    class PortalsController < PortalFrontendController
      before_action :find_supplier_company, :find_portal, :permit_user_access
      require 'will_paginate/array'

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

      def invitation_accepted
        portal_user = current_user.portal_users.find_by(portal: @portal)
        portal_user.accepted! if portal_user.invited?
      end
    end
  end
end
