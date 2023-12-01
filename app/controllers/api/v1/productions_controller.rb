module Api
  module V1
    class ProductionsController < ApiController
      def index
        @productions = Production.filtred_params(params).all
        render json: @productions, status: :ok
      end

      def show
        @production = Production.find_by(id: params[:id])
        if @production.nil?
          error_info = { error: 'production-not-found' }
          render json: error_info.to_json, status: :not_found
        else
          render json: @production, status: :ok
        end
      end

      def create
        @production = Production.new(production_params)
        if @production.save
          render json: @production, status: :ok
        else
          render json: { errors: @production.errors }, status: :unprocessable_entity
        end
      end

      def update
        @production = Production.find(params[:id])
        if @production.update(production_params)
          render json: @production, status: :ok
        else
          render json: { errors: @production.errors }, status: :unprocessable_entity
        end
      end

      private

      def production_params
        params.permit(
          :id,
          :uuid,
          :number,
          :user_id,
          :date,
          :reference,
          :product_id,
          :machine_id,
          :quantity,
          :defective_quantity,
          :duration,
          :labor_time,
          :order_id,
          :workorder_id,
          :total_weight,
          :unit_weight,
          *custom_properties
        )
      end

      def custom_properties
        CustomProperty.where(related_model: 'Production').pluck(:internal_name)
      end
    end
  end
end
