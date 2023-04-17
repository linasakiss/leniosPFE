module Api
  module V1
    class OtcountController < ApiController
      def create
        ot_count = Timeseries::OtCount.new(@current_company.subdomain)
        if ot_count.create(point_params.to_h)
          render json: true, status: :ok
        else
          render json: { errors: ot_count.errors.full_messages }, status: :unprocessable_entity
        end
      end

      private

      def point_params
        array_params = params.permit(_json: %w[uuid product_id machine_id processed speed counter_type timestamp count sensor_id])
        array_params.empty? ? params.permit(:uuid, :product_id, :machine_id, :processed, :speed, :counter_type, :timestamp, :count, :sensor_id) : array_params
      end
    end
  end
end
