module Api
  module V1
    class OrdersController < ApiController
      before_action :decorate_order, only: %i[show update]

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

      def update
        @order = Order.smart_find(params[:id])
        @order = CustomPropertyDecorator.new(@order)
        customer = Customer.find_by(reference: order_params[:customer_ref]) if order_params[:customer_ref]

        @order.customer = customer if order_params[:internal] == false || @order.internal == false && customer.present?
        if @order.update(order_params.except(:customer_ref, :customer_name))
          render json: @order.serialized, status: :ok
        else
          render json: { errors: @order.errors.full_messages }, status: :unprocessable_entity
        end
      end

      def create
        @order = CustomPropertyDecorator.new(Order.new)
        if order_params[:customer_ref] && order_params[:internal] == false
          customer = Customer.find_by(reference: order_params[:customer_ref])
          customer ||= Customer.find_or_create_by(reference: order_params[:customer_ref])
          customer.name = order_params[:customer_name] if order_params[:customer_name].present?
          @order.customer = customer if customer.present?
          customer.save if customer.changed?
        elsif order_params[:internal] == false && order_params[:customer_ref].blank?
          render json: { error: 'customer_ref_required_for_external_order' }, status: :unprocessable_entity
          return
        end

        @order.assign_attributes(order_params.except(:customer_ref, :customer_name))
        order_params[:internal] == false || @order.internal == false && customer.present? ? @order.customer = customer : @order.internal = true
        if @order.save
          @order.update(ordered_by: @current_app)
          render json: @order.serialized, status: :ok

        else
          render json: { errors: @order.errors }, status: :unprocessable_entity
        end
      end

      private

      def order_params
        params.permit(
          :number,
          :uuid,
          :reference,
          :duedate,
          :customer_ref,
          :customer_name,
          :step,
          :note,
          :user_id,
          :internal,
          *custom_properties,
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

      def decorate_order
        @order = CustomPropertyDecorator.new(@order)
      end
    end
  end
end
