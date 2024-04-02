module Api
  module V1
    class SensorsController < ApiController
      before_action :set_sensor, only: %i[show update]

      def index
        @sensors = Sensor.all
        render json: @sensors, status: :ok
      end

      def show
        render json: @sensor, status: :ok
      end

      def create
        @sensor = Sensor.new(sensor_params)
        if @sensor.save
          render json: @sensor, status: :created
        else
          render json: { errors: @sensor.errors.full_messages }, status: :unprocessable_entity
        end
      end

      def update
        if @sensor.update(sensor_params)
          render json: @sensor, status: :ok
        else
          render json: { errors: @sensor.errors.full_messages }, status: :unprocessable_entity
        end
      end

      private

      def set_sensor
        @sensor = Sensor.find_by(id: params[:id])
        return if @sensor

        render json: { error: 'Sensor not found' }, status: :not_found
      end

      def sensor_params
        type = params.dig(:sensor, :type) || params.dig(:flow, :type) || params.dig(:counter, :type) || params.dig(:energy, :type)
        case type
        when 'Counter'
          params.require(:counter).permit(:name, :reference, :machine_id, :uuid, :type, :sensor_type, :status)
        when 'Flow'
          params.require(:flow).permit(:name, :reference, :machine_id, :uuid, :type, :sensor_type, :status, :conversion_coefficient, :counter_sensor_id, :downtime_deadband)
        when 'Energy'
          params.require(:energy).permit(:name, :reference, :machine_id, :uuid, :type, :sensor_type, :status, :unit)
        else
          params.require(:sensor).permit(:name, :reference, :machine_id, :uuid, :type, :sensor_type, :status, :unit)
        end
      end
    end
  end
end
