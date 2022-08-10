module Api
  module V1
    class WarehousesController < ApiController
      def update_product_quantity
        @warehouse = Warehouse.find_by(id: product_params[:warehouse_id])
        if @warehouse.update_stock(product_params, @current_app)
          render json: true, status: :ok
        else
          render json: { errors: @warehouse.errors.full_messages }, status: :unprocessable_entity
        end
      end

      private

      def product_params
        params.permit(
          :warehouse_id,
          :product_id,
          :user_id,
          :quantity,
          :total_weight,
          :piece_weight
        )
      end
    end
  end
end
