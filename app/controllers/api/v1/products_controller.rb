module Api
  module V1
    class ProductsController < ApiController
      before_action :find_product, only: %i[show update]

      def index
        @products = Product.filtred_params(params).all
        render json: @products, status: :ok
      end

      def show
        render json: @product, status: :ok
      end

      def update
        if @product.update(product_params)
          render json: @product, status: :ok
        else
          render json: { errors: @product.errors.full_messages }, status: :unprocessable_entity
        end
      end

      def create
        @product = Product.new(product_params)
        if @product.save
          render json: @product, status: :ok
        else
          render json: { errors: @product.errors }, status: :unprocessable_entity
        end
      end

      private

      def product_params
        params.require(:product).permit(
          :id,
          :name,
          :quantity,
          :is_component,
          :is_final_product,
          :uuid,
          :tag_name,
          :reference,
          :code,
          :weight,
          :is_semi_finished,
          :product_category_id,
          *custom_properties
        )
      end

      def find_product
        @product = Product.find_by(reference: params[:id])
        return unless @product.nil?

        error_info = { error: 'Product-not-found' }
        render json: error_info.to_json, status: :not_found
      end

      def custom_properties
        CustomProperty.where(related_model: 'Product').pluck(:internal_name)
      end
    end
  end
end
