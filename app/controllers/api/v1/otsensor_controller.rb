module Api
  module V1
    class OtsensorController < ApiController
      def create
        ot_sensor = Timeseries::OtSensor.new(@current_company.subdomain)
        if ot_sensor.create(point_params.to_h)
          render json: true, status: :ok
        else
          render json: { errors: ot_sensor.errors.full_messages }, status: :unprocessable_entity
        end
      end

      private

      def point_params
        multi_points_array_params = params.permit(_json: %w[uuid machine_id timestamp sensor_name sensor_value sensor_id])
        single_point_params = params.permit(:uuid, :machine_id,  :timestamp, :sensor_name, :sensor_value, :sensor_id)
        single_point_params[:sensor_value] = single_point_params[:sensor_value].to_f if single_point_params[:sensor_value]
        multi_points_array_params['_json'].each { |point_params| point_params[:sensor_value] = point_params[:sensor_value].to_f if point_params[:sensor_value] } unless multi_points_array_params.empty?
        multi_points_array_params.empty? ? single_point_params : multi_points_array_params
      end
    end
  end
end
