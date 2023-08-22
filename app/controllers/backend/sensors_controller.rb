module Backend
  class SensorsController < BackendController
    before_action :set_since_till_params, :set_machines

    def index
      @sensors = Sensor.all.filtred_params(params)
    end

    def show
      @sensor = Sensor.find(params[:id])
      ot_sensor = Timeseries::OtSensor.new(@current_company.subdomain)
      @sensors = ot_sensor.where_data(date_since, date_till, sensor_id: @sensor.id)&.group_by { |point| point['sensor_name'] } if @current_company.connected_factory
      @sorted_energy_consumptions_datapoints = Machine.new.calculate_consumed_electricity(date_since, date_till, sensor_id: @sensor.id)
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
        redirect_to sensor_path
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def sensor_params
      params.require(:sensor).permit(:name, :machine_id, :uuid, :type, :sensor_type, :status)
    end

    private

    def set_since_till_params
      params[:till] = if params[:current]
                        Time.zone.today.end_of_day
                      else
                        params[:till].present? ? parse_till_params(:till) : Time.zone.today.end_of_day
                      end
      params[:since] = params[:since].present? ? parse_since_params(:since) : Time.zone.now.beginning_of_month
    end

    def parse_since_params(key)
      params[key] = DateTime.parse(params[key]).beginning_of_day
    end

    def parse_till_params(key)
      params[key] = DateTime.parse(params[key]).end_of_day
    end

    def date_till
      params[:till].present? ? DateTime.parse(params[:till].to_s).end_of_day : Time.zone.today.end_of_day
    end

    def date_since
      params[:since].present? ? DateTime.parse(params[:since].to_s).beginning_of_day : Time.zone.today.beginning_of_day
    end

    def set_machines
      @machines = Machine.undeleted_machine
    end
  end
end
