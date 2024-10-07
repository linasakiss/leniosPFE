module Api
  module V1
    class OtsensorController < ApiController
      def create
        ot_sensor = Timeseries::OtSensor.new(@current_company.subdomain)
        if ot_sensor.create(point_params.to_h)
          sensor = Sensor.find_by(reference: point_params[:id])

          if point_params['_json']&.count.to_i > 1
            point_params['_json'].each do |point|
              sensor = Sensor.find_by(reference: point[:id])

              next unless sensor.alerts&.any?

              value = point[:v].to_f
              t = point[:t].present? ? Time.zone.parse(point[:t]) : Time.zone.now
              sensor.check_alerts_and_notify(value, t)
            end
            render json: true, status: :ok
          elsif sensor
            if sensor.alerts&.any?
              value = point_params[:v].to_f
              t = point_params[:t].present? ? Time.zone.parse(point_params[:t]) : Time.zone.now
              sensor.check_alerts_and_notify(value, t)
            end
            render json: true, status: :ok
          else
            render json: { errors: ['Sensor not found or no alert configured'] }, status: :not_found
          end
        else
          render json: { errors: ot_sensor.errors.full_messages }, status: :unprocessable_entity
        end
      end

      private

      def point_params
        multi_points_array_params = params.permit(_json: %w[id t v])
        single_point_params = params.permit(:id, :t, :v)
        single_point_params[:v] = single_point_params[:v].to_f if single_point_params[:v]
        multi_points_array_params['_json'].each { |point_params| point_params[:v] = point_params[:v].to_f if point_params[:v] } unless multi_points_array_params.empty?
        multi_points_array_params.empty? ? single_point_params : multi_points_array_params
      end
    end
  end
end
