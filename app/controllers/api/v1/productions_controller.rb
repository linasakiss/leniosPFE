module Api
  module V1
    class ProductionsController < ApiController
      def index
        @productions = Production.last(50)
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
        @production = Productions::Finder.find_product(@current_company, production_params, params[:product_name])
        if @production.save
          if @production.workorder
            @production.workorder.complete? ? @production.workorder.completed! : @production.workorder.pending!
          end
          render json: @production, status: :ok
        else
          render json: @production.errors, status: :unprocessable_entity
        end
      end

      def update
        @production = Production.find(params[:id])
        if @production.update(production_params)
          render json: @production, status: :ok
        else
          render json: @production.errors, status: :unprocessable_entity
        end
      end

      private

      def production_params
        params.require(:production).permit(
          :uuid,
          :number,
          :user_id,
          :end_date,
          :product_id,
          :product_name,
          :product_ref,
          :machine_id,
          :quantity,
          :defective_quantity,
          :duration,
          :labor_time,
          :order_id,
          :workorder_id
        )
      end
    end
  end
end
