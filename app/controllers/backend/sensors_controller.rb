module Backend
  class SensorsController < BackendController
    def index
      @sensors = Sensor.all
    end

    def show
      @sensor = Sensor.find(params[:id])
    end

    def new
      @sensor = Sensor.new
      @sensor.uuid = SecureRandom.uuid
    end

    def create
      @sensor = Sensor.new(sensor_params)
      if @sensor.save
        redirect_to sensors_path
      else
        render :new, status: :unprocessable_entity
      end
    end

    def destroy
      @sensor = Sensor.find(params[:id])
      if @sensor.destroy
        redirect_to sensors_path
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
      @sensor = Sensor.find(params[:id])
    end

    def update
      @sensor = Sensor.find(params[:id])
      if @sensor.update(sensor_params)
        redirect_to sensors_path
      else
        render :new, status: :unprocessable_entity
      end
    end

    def sensor_params
      params.require(:sensor).permit(:name, :machine_id, :uuid, :type, :sensor_type, :general)
    end
  end
end
