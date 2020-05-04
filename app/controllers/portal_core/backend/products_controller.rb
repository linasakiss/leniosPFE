module PortalCore
  module Backend
    class ProductsController < PortalBackendController
      before_action :set_portal

      def new
        @product = @portal.portal_products.new
        @products = Product.where(is_final_product: true).where.not(uuid: @portal.portal_products.pluck(:product_uuid))
      end

      def create
        portal_product = @portal.portal_products.new(portal_product_params)
        if portal_product.save
          redirect_to portal_path(uuid: @portal.uuid), notice: t('.notice')
        else
          redirect_to portal_path(uuid: @portal.uuid), alert: portal_product.errors.full_messages.join(', ')
        end
      end

      def destroy
        @portal.portal_products.find(params[:id]).destroy
        redirect_to portal_path(uuid: @portal.uuid), notice: t('.notice')
      end

      private

      def portal_product_params
        params.require(:portal_product).permit(:product_uuid, :max_quantity, :min_quantity, :note)
      end
    end
  end
end
