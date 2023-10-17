module Api
  module V1
    class WorkordersController < ApiController
      def index
        @workorders = Workorder.all.limit(100)
        render json: @workorders, status: :ok
      end

      def show
        @workorder = Workorder.find_by(id: params[:id])
        if @workorder.nil?
          error_info = { error: 'workorder-not-found' }
          render json: error_info.to_json, status: :not_found
        else
          render json: @workorder, status: :ok
        end
      end

      def create
        order = Order.new(internal: true, duedate: params[:duedate], note: workorder_params[:name], reference: params[:order_ref], number: workorder_params[:number])
        return unless order.save

        @workorder = order.workorders.build(product_id: workorder_params[:product_id], order_id: order.id, quantity: workorder_params[:quantity])
        if @workorder.save
          render json: @workorder, status: :ok
        else
          render json: { errors: @workorder.errors }, status: :unprocessable_entity
        end
      end

      def update
        order = Order.find(workorder_params[:order_id])
        @workorder = order.workorders.find(params[:id])
        if @workorder.update(workorder_params)
          render json: @workorder, status: :ok
        else
          render json: { errors: @workorder.errors }, status: :unprocessable_entity
        end
      end

      def close_workorder
        @workorder = Workorder.find_by(reference: params[:id])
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
          :product_id,
          :product_name,
          :product_ref,
          :quantity,
          :name,
          :order_id,
          :order_ref,
          :duedate,
          :number,
          :status,
          :reference
        )
      end
    end
  end
end
