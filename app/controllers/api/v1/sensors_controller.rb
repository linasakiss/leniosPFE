module Api
  module V1
    class SensorsController < ApiController
      def index
        @sensors = Sensor.all
        render json: @sensors, status: :ok
      end

      def show
        @sensor = Sensor.find(params[:id])
        if @sensor.nil?
          error_info = { error: 'sensor-not-found' }
          render json: error_info.to_json, status: :not_found
        else
          render json: @sensor, status: :ok
        end
      end

      def create
        @sensor = Machine.new(sensor_params)
        if @sensor.save
          @sensor.reload
          render json: @sensor, status: :ok
        else
          render json: { errors: @sensor.errors }, status: :unprocessable_entity
        end
      end

      def update
        @sensor = Sensor.find(params[:id])
        if @sensor.nil?
          error_info = { error: 'sensor-not-found' }
          return render json: error_info.to_json, status: :not_found
        end

        if @sensor.update(sensor_params)
          render json: @sensor, status: :ok
        else
          render json: { errors: @sensor.errors }, status: :unprocessable_entity
        end
      end

      private

      def sensor_params
        params.require(:sensor).permit(
          :bad_parts_count,
          :all_parts_count,
          :name,
          :good_parts_count
        )
      end
    end
  end
end
