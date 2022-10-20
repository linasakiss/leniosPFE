module Api
  module V1
    class OrdersController < ApiController
      def index
        @orders = Order.external.includes(:customer).filtred_params(params).all
        render json: @orders, status: :ok
      end

      def show
        @order = Order.smart_find(params[:id])
        if @order.nil?
          error_info = { error: 'order-not-found' }
          render json: error_info.to_json, status: :not_found
        else
          render json: @order, status: :ok
        end
      end

      def create
        @order = Order.new(order_params)
        if @order.save
          @order.update(ordered_by: @current_app)
          render json: @order, status: :ok
        else
          render json: { errors: @order.errors }, status: :unprocessable_entity
        end
      end

      private

      def order_params
        params.require(:order).permit(
          :number,
          :uuid,
          :reference,
          :duedate,
          :customer_id,
          :step,
          :note,
          *custom_properties,
          :user_id,
          demand_line_items_attributes: %i[
            product_id
            product_uuid
            product_ref
            quantity
          ]
        )
      end

      def custom_properties
        CustomProperty.where(related_model: 'Order').pluck(:internal_name)
      end
    end
  end
end
