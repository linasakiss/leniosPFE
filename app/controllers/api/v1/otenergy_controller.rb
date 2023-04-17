module Api
  module V1
    class OtenergyController < ApiController
      def create
        ot_energy = Timeseries::OtEnergy.new(@current_company.subdomain)
        if ot_energy.create(point_params.to_h)
          render json: true, status: :ok
        else
          render json: { errors: ot_energy.errors.full_messages }, status: :unprocessable_entity
        end
      end

      private

      def point_params
        multi_points_array_params = params.permit(_json: %w[uuid machine_id timestamp unit value name sensor_id])
        single_point_params = params.permit(:uuid, :machine_id,  :timestamp, :value, :name, :unit, :sensor_id)
        single_point_params[:value] = single_point_params[:value].to_f if single_point_params[:value]
        multi_points_array_params['_json'].each { |point_params| point_params[:value] = point_params[:value].to_f if point_params[:value] } unless multi_points_array_params.empty?
        multi_points_array_params.empty? ? single_point_params : multi_points_array_params
      end
    end
  end
end
