module Api
  module V1
    class OtflowController < ApiController
      def create
        ot_flow = Timeseries::OtFlow.new(@current_company.subdomain)
        formatted_payload = point_params[:values].map { |hash| hash.merge(timestamp: hash['timestamp'] || hash['t']&.to_s&.slice(0..9)&.to_i) }
        if ot_flow.create(formatted_payload)
          Delayed::Job.enqueue(OT::FlowJob.new(@current_company.subdomain))
          render json: true, status: :ok
        else
          render json: { errors: ot_flow.errors.full_messages }, status: :unprocessable_entity
        end
      end

      private

      def point_params
        params.require(:otflow).permit(:timestamp, values: %i[id v q t])
      end

      # def point_params
      #   multi_points_array_params = params.permit(_json: %w[uuid machine_id timestamp sensor_name sensor_value sensor_id])
      #   single_point_params = params.permit(:uuid, :machine_id,  :timestamp, :sensor_name, :sensor_value, :sensor_id)
      #   single_point_params[:sensor_value] = single_point_params[:sensor_value].to_f if single_point_params[:sensor_value]
      #   multi_points_array_params['_json'].each { |point_params| point_params[:sensor_value] = point_params[:sensor_value].to_f if point_params[:sensor_value] } unless multi_points_array_params.empty?
      #   multi_points_array_params.empty? ? single_point_params : multi_points_array_params
      # end
    end
  end
end
