module Api
  module V1
    class WarehousesController < ApiController
      before_action :find_warehouse, only: %i[show update]

      def index
        @warehouses = Warehouse.undeleted_warehouse.filtred_params(params).all
        render json: @warehouses, status: :ok
      end

      def show
        if @warehouse.nil?
          error_info = { error: 'warehouse-not-found' }
          render json: error_info.to_json, status: :not_found
        else
          render json: @warehouse, status: :ok
        end
      end

      def create
        @warehouse = Warehouse.new(warehouse_params)
        if @warehouse.save
          render json: @warehouse, status: :ok
        else
          render json: { errors: @warehouse.errors }, status: :unprocessable_entity
        end
      end

      def update
        if @warehouse.update(warehouse_params)
          render json: @warehouse, status: :ok
        else
          render json: { errors: @warehouse.errors.full_messages }, status: :unprocessable_entity
        end
      end

      def update_product_quantity
        @warehouse = Warehouse.find_by(id: product_params[:warehouse_id])
        if @warehouse.update_stock(product_params, @current_app)
          render json: true, status: :ok
        else
          render json: { errors: @warehouse.errors.full_messages }, status: :unprocessable_entity
        end
      end

      private

      def find_warehouse
        @warehouse = Warehouse.find_by(id: params[:id])
      end

      def warehouse_params
        params.require(:warehouse).permit(:name, :description, :note, warehouse_area_ids: [])
      end

      def product_params
        params.permit(
          :warehouse_id,
          :product_id,
          :user_id,
          :quantity,
          :total_weight,
          :piece_weight,
          :note
        )
      end
    end
  end
end
