module PortalCore
  module Backend
    class ProductsController < PortalBackendController
      before_action :set_portal
      before_action :set_paper_trail_whodunnit

      def user_for_paper_trail
        current_user.email
      end

      def deleted_portal_products
        @portal = Portal.find_by(uuid: params[:portal_uuid])
        deleted_portal_products_versions = PaperTrail::Version.where(item_type: 'PortalProduct', event: 'destroy')
        @deleted_portal_products = deleted_portal_products_versions.select { |deleted_portal_product| deleted_portal_product.reify if deleted_portal_product.reify.portal_id == @portal.id }
      end

      def history
        @portal_product = PortalProduct.find(params[:id])
        @versions = @portal_product.versions.reverse
      end

      def deleted_portal_product
        version = PaperTrail::Version.find(params[:version_id])
        @portal_product = version.reify
        @versions = @portal_product.versions
        @portal = Portal.find_by(uuid: params[:uuid])
        @product = Product.find(params[:id])
      end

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
