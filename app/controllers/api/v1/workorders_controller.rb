module Api
  module V1
    class WorkordersController < ApiController
      before_action :set_workorder, only: %i[show update close_workorder destroy]
      before_action :set_product, only: %i[create update]
      def index
        @workorders = Workorder.all.limit(100)
        render json: @workorders, status: :ok
      end

      def show
        @workorder = Workorder.find_by(reference: params[:id])
        if @workorder.nil?
          error_info = { error: 'workorder-not-found' }
          render json: error_info.to_json, status: :not_found
        else
          render json: @workorder, status: :ok
        end
      end

      def create
        if params[:order].present? && order_params[:reference].present?
          order = Order.find_or_initialize_by(reference: order_params[:reference])
          customer = Customer.find_by(reference: order_params[:customer_ref]) if order_params[:customer_ref]

          order.duedate = order_params[:duedate] if order_params[:duedate]
          order.quantity = order_params[:quantity] if order_params[:quantity]
          order.number = order_params[:number] || Order.maximum(:number).to_i + 1

          order.note = order_params[:note] if order_params[:note]
          order.internal = order_params[:internal] unless order_params[:internal].nil?
          order_params[:internal] == false && customer.present? ? order.customer = customer : order.internal = true
          order.save! if order.changed?

          return render json: { errors: order.errors }, status: :unprocessable_entity unless order.valid?

          @workorder = order.workorders.build(workorder_params.except(:product_ref))

        else
          @workorder = Workorder.new(workorder_params.except(:product_ref))
        end
        @workorder.product_id = @product.id if @product.present?

        if @workorder.save
          render json: @workorder, status: :ok
        else
          render json: { errors: @workorder.errors }, status: :unprocessable_entity
        end
      end

      def update
        if params[:order].present? && order_params[:reference].present?
          order = Order.find_or_create_by(reference: order_params[:reference])
          customer = Customer.find_by(reference: order_params[:customer_ref]) if order_params[:customer_ref]

          order.duedate = order_params[:duedate] if order_params[:duedate]
          order.quantity = order_params[:quantity] if order_params[:quantity]
          order.number = order_params[:number] if order_params[:number]
          order.note = order_params[:note] if order_params[:note]
          order.internal = order_params[:internal] unless order_params[:internal].nil?
          order.customer = customer if order_params[:internal] == false || order.internal == false && customer.present?
          order.save! if order.changed?

          return render json: { errors: order.errors }, status: :unprocessable_entity unless order.valid?

        end
        return render json: { error: 'Workorder-not-found' }, status: :unprocessable_entity unless @workorder

        @workorder.product_id = @product.id if @product.present? && @workorder.product_id != @product.id
        if @workorder.update(workorder_params.except(:product_ref))
          render json: @workorder, status: :ok
        else
          render json: { errors: @workorder.errors }, status: :unprocessable_entity
        end
      end

      def close_workorder
        if @workorder.nil?
          error_info = { error: 'workorder-not-found' }
          render json: error_info.to_json, status: :not_found
        elsif @workorder.update_columns(quantity: @workorder.produced_quantity, status: 4, machine_id: nil)
          render json: true, status: :ok
        else
          render json: { errors: @workorder.errors }, status: :unprocessable_entity
        end
      end

      def destroy
        @workorder = Workorder.find_by(id: params[:id])
        if @workorder.nil?
          error_info = { error: 'workorder-not-found' }
          render json: error_info.to_json, status: :not_found
        else
          @workorder.destroy
          render json: @workorder, status: :ok
        end
      end

      private

      def workorder_params
        params.require(:workorder).permit(
          :product_ref,
          :quantity,
          :name,
          :status,
          :reference,
          :number,
          :duedate
        )
      end

      def order_params
        params.require(:order).permit(
          :step,
          :reference,
          :duedate,
          :number,
          :note,
          :internal,
          :customer_ref
        )
      end

      def set_workorder
        @workorder = Workorder.find_by(reference: params[:id])
        render json: { error: 'workorder-not-found' }, status: :not_found unless @workorder
      end

      def set_product
        return unless workorder_params[:product_ref]

        @product = Product.find_by(reference: workorder_params[:product_ref])
        render json: { error: 'product-not-found' }, status: :not_found unless @product
      end
    end
  end
end
