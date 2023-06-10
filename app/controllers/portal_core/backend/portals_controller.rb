module PortalCore
  module Backend
    class PortalsController < PortalBackendController
      before_action :set_portal, only: %i[show edit update preview]

      require 'will_paginate/array'

      def index
        @portals = @current_company.portals.filtred_params(params[:search])
      end

      def new
        @portal = ::Portal.new(supplier_id: @current_company.id)
      end

      def create
        return redirect_to portals_path, alert: t('.customer_not_selected') if portal_params[:supplier_customer_id].blank?

        @portal = PortalCore::Portal::CreationService.new(@current_company, portal_params).call
        return render :new if @portal.errors.count.positive?

        @portal.reload
        redirect_to portal_path(uuid: @portal.uuid), notice: t('.notice')
      end

      def show
        @portal_products = @portal.portal_products.paginate(page: params[:page], per_page: 10)
        @portal_users = @portal.portal_users
      end

      def edit; end

      def update
        return redirect_to poratl_path(uuid: @portal.uuid), alert: t('.alert') if supplier_customer_changed?

        if @portal.update(portal_params)
          redirect_to portal_path(uuid: @portal.uuid), notice: t('.notice')
        else
          render :edit
        end
      end

      def preview
        @portal_order = @portal.portal_orders.new
        @portal_products = @portal.portal_products_with_instances(params, @portal.supplier.subdomain).paginate(page: params[:page], per_page: 10)
        render 'portal_core/frontend/portals/show'
      end

      private

      def supplier_customer_changed?
        @portal.supplier_customer_id != portal_params[:supplier_customer_id]
      end

      def set_portal
        @portal = @current_company.portals.find_by(uuid: params[:uuid])
        return redirect_to portals_path, alert: 'Forbidden' if @portal.nil?
      end

      def portal_params
        params.require(:portal).permit(:supplier_customer_id, :minimum_delivery_days, :interactive, :show_global_status, :show_stock, :show_production_status)
      end
    end
  end
end
