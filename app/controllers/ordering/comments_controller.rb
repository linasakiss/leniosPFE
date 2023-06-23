module Ordering
  class CommentsController < OrderingController
    before_action :set_comment, only: %i[destroy]

    def create
      find_order
      @comment = Comment.new(comment_params)
      portal_order = PortalOrder.find_by(uuid: @order.customer.uuid)
      @comment.user_id = current_user.id if current_user
      @comment.portal_order_id = portal_order.id if portal_order
      if @comment.save
        redirect_to order_path(@order), notice: t('.notice')
      else
        redirect_to board_orders_path, alert: t('.alert')
      end
    end

    def destroy
      if @comment.destroy
        redirect_to board_orders_path, notice: t('.notice')
      else
        redirect_to board_orders_path, alert: "Error: #{@comment.errors}"
      end
    end

    private

    def set_comment
      @comment = Comment.find(params[:id])
    end

    def find_order
      @order = Order.find(params[:order_id])
    end

    def find_user
      @user = User.find(params[:id])
    end

    def comment_params
      params.require(:comment).permit(:content, :portal_user_id, :portal_order_id, :company_id, :order_id, :user_id, :read)
    end
  end
end
