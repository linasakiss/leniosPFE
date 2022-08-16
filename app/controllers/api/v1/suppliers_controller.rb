module Api
  module V1
    class SuppliersController < ApiController
      def index
        @suppliers = Supplier.filtred_params(params).all
        render json: @suppliers, except: %i[created_at updated_at], status: :ok
      end

      def show
        @supplier = Supplier.find_by(id: params[:id])
        if @supplier.nil?
          error_info = { error: 'supplier-not-found' }
          render json: error_info.to_json, status: :not_found
        else
          render json: @supplier, except: %i[created_at updated_at], status: :ok
        end
      end

      def create
        @supplier = Supplier.new(supplier_params)
        if @supplier.save
          render json: @supplier, except: %i[created_at updated_at], status: :ok
        else
          render json: { errors: @supplier.errors }, status: :unprocessable_entity
        end
      end

      def update
        @supplier = Supplier.find_by(id: params[:id])
        if @supplier.update(supplier_params)
          render json: @supplier, except: %i[created_at updated_at], status: :ok
        else
          render json: { errors: @supplier.errors }, status: :unprocessable_entity
        end
      end

      private

      def supplier_params
        params.require(:supplier).permit(
          :name,
          :contact_name,
          :email,
          :telephone,
          :portal_url,
          :uuid
        )
      end
    end
  end
end
