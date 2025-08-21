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
        warehouse = Warehouse.undeleted_warehouse.find_or_create_by(reference: batch_params[:warehouse_ref])
        warehouse.name = batch_params[:warehouse_name] if batch_params[:warehouse_name].present?
        warehouse.save if warehouse.changed?

        return render_error('Warehouse not found') if warehouse.nil?

        batch_number = batch_params[:batch_number]
        return render_error('Batch Number not found') if batch_number.nil?

        product_ref = batch_product_params[:reference]
        return render_error('Product Reference not found') if product_ref.nil?

        quantity = product_params[:quantity]

        return render_error('Quantity not found') if quantity.nil?

        product = Product.find_or_initialize_by(reference: product_ref)
        product.assign_attributes(batch_product_params.compact)
        product.save if product.changed?

        return render_error('Product not found') if product.nil?

        batch = Batch.find_or_initialize_by(reference: batch_number)
        batch.assign_attributes(
          quantity: quantity,
          product: product,
          number: batch_number
        )
        # warehouses_product.update(quantity: quantity)
        if batch.save!
          batch.product.transactions.inbound.destroy_all
          Transaction.create!(
            product: product,
            warehouse: warehouse,
            transaction_type: 'in',
            quantity: quantity,
            transactorable: @current_app,
            batch_id: batch.id
          )
          render json: batch, status: :ok
        else
          render json: { errors: batch.errors.full_messages }, status: :unprocessable_entity
        end
      end

      private

      def render_error(message)
        render json: { error: message }, status: :unprocessable_entity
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

      def batch_product_params
        params.require(:product).permit(:name, :quantity, :is_component, :is_semi_finished, :is_final_product, :uuid, :tag_name, :reference, :code, :weight)
      end

      def batch_params
        params.permit(:warehouse_ref, :batch_ref, :batch_number, :product_ref, :product_name, :quantity, :warehouse_name)
      end
    end
  end
end
