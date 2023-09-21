module Api
  module V1
    class OperatorsController < ApiController
      before_action :find_operator, only: %i[show update]

      def index
        @operators = Operator.all
        render json: @operators, status: :ok
      end

      def show
        if @operator.nil?
          error_info = { error: 'operator-not-found' }
          render json: error_info.to_json, status: :not_found
        else
          render json: @operator, status: :ok
        end
      end

      def create
        @operator = Operator.new(operator_params)
        function = Function.find_by(reference: function_params[:function_ref])
        @operator.function_id = function.id if function
        if @operator.save
          render json: @operator, status: :created
        else
          render json: { error: @operator.errors.full_messages }, status: :unprocessable_entity
        end
      end

      def update
        function = Function.find_by(reference: function_params[:function_ref])
        @operator.function_id = function.id if function
        if params[:operator].present? ? @operator.update(operator_params) : @operator.save
          render json: @operator
        else
          render json: { error: @operator.errors.full_messages }, status: :unprocessable_entity
        end
      end

      private

      def operator_params
        params.require(:operator).permit(:full_name, :number, machine_ids: [])
      end

      def find_operator
        @operator = Operator.find_by(id: params[:id])
      end

      def function_params
        params.permit(:function_ref)
      end
    end
  end
end
