module PortalCore
  module Frontend
    class CommentsController < PortalFrontendController
      before_action :find_supplier_company, :find_portal, :find_order

      def create
        @portal_order = PortalOrder.find(comment_params[:portal_order_id])
        @comment = current_user.comments.new(comment_params)
        if @comment.save
          redirect_to board_purchase_orders_path, notice: t('.notice')
        else
          render template: 'supply/purchase_orders/show', alert: @comment.errors.full_messages.join(',')
        end
      end

      def destroy
        @portal.comments.find(params[:id]).destroy
        redirect_to portal_path(uuid: @portal.uuid), notice: t('.notice')
      end

      private

      def comment_params
        params.require(:comment).permit(:content, :portal_id, :portal_user_id, :company_id, :portal_order_id, :order_id, :user_id, :read)
      end

      def find_portal
        @portal = @current_company.foreign_portals.find_by(supplier: @supplier_company)
      end

      def find_order
        return @portal_order = @portal.portal_orders.find_by(uuid: params[:uuid]) if params[:uuid]
      end

      def find_supplier_company
        @supplier_company = Company.find_by(subdomain: params[:supplier_subdomain])
      end
    end
  end
end
