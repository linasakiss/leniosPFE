module PortalCore
  module Backend
    class PortalsController < PortalBackendController
      before_action :set_portal, only: %i[show edit update preview destroy]
      before_action :set_paper_trail_whodunnit

      require 'will_paginate/array'

      def user_for_paper_trail
        current_user.email
      end

      def deleted_portals
        @deleted_portals = PaperTrail::Version.where(item_type: 'Portal', event: 'destroy')
        @portals = @deleted_portals.map(&:reify)
      end

      def history
        @portal = @current_company.portals.find_by(uuid: params[:uuid])
        @versions = @portal.versions.includes(:item).reverse
      end

      def deleted_portal
        version = PaperTrail::Version.find(params[:version_id])
        @portal = version.reify
        @versions = @portal.versions.includes(:item)
      end

      def index
        @portals = @current_company.portals.includes(:customer, :supplier_customer).filtred_params(params[:search])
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
        return redirect_to portal_path(uuid: @portal.uuid), alert: t('.alert') if supplier_customer_changed?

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

      def destroy
        @portal.destroy
        redirect_to portals_path, notice: t('.notice')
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
