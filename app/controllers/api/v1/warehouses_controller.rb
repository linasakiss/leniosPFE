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
        warehouse = Warehouse.undeleted_warehouse.find_by(id: product_params[:warehouse_id])
        return render_error('Warehouse not found') if warehouse.nil?

        if warehouse.update_stock(product_params, @current_app)
          render json: warehouse, status: :ok
        else
          render json: { errors: warehouse.errors.full_messages }, status: :unprocessable_entity
        end
      end

      # Update WarehousesProduct Quantity without Transaction
      def update_warehouses_product_quantity
        warehouse = Warehouse.undeleted_warehouse.find_by(reference: product_params[:warehouse_id])
        product_ref = product_params[:id]
        quantity = product_params[:quantity]

        return render_error('Product reference not found') if product_ref.nil?
        return render_error('Quantity not found') if quantity.nil?
        return render_error('Warehouse not found') if warehouse.nil?

        product = Product.find_by(reference: product_ref)
        return render_error('Product not found') if product.nil?

        warehouses_product = WarehousesProduct.find_by(warehouse_id: warehouse.id, product_id: product.id)
        if warehouses_product.update(quantity: quantity)
          render json: warehouses_product, status: :ok
        else
          render json: { errors: warehouses_product.errors.full_messages }, status: :unprocessable_entity
        end
      end

      private

      def render_error(message)
        render json: { error: message }, status: :not_found
      end

      def find_warehouse
        @warehouse = Warehouse.find_by(id: params[:id])
      end

      def warehouse_params
        params.require(:warehouse).permit(:name, :description, :note, warehouse_area_ids: [])
      end

      def product_params
        params.permit(
          :id,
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
