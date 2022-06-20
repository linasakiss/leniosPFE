module Api
  module V1
    class CustomersController < ApiController
      def index
        @customers = Customer.filtred_params(params).all
        render json: @customers, status: :ok
      end

      def show
        @customer = Customer.smart_find(params[:id])
        if @customer.nil?
          error_info = { error: 'customer-not-found' }
          render json: error_info.to_json, status: :not_found
        else
          render json: @customer, status: :ok
        end
      end

      def create
        @customer = Customer.new(customer_params)
        if @customer.save
          render json: @customer, status: :ok
        else
          render json: { errors: @customer.errors }, status: :unprocessable_entity
        end
      end

      def update
        @customer = Customer.smart_find(params[:id])
        if @customer.update(customer_params)
          render json: @customer, status: :ok
        else
          render json: { errors: @customer.errors }, status: :unprocessable_entity
        end
      end

      private

      def customer_params
        params.require(:customer).permit(
          :uuid,
          :reference,
          :name,
          :contact_name,
          :telephone,
          :email,
          :note
        )
      end
    end
  end
end
