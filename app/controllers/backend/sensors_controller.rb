module Backend
  class SensorsController < BackendController
    before_action :set_since_till_params, :set_machines

    def index
      @sensors = Sensor.all.filtred_params(params).order(:id)
    end

    def show
      @sensor = Sensor.find(params[:id])
      ot_sensor = Timeseries::OtSensor.new(@current_company.subdomain)
      @sensors = ot_sensor.where_data(date_since, date_till, sensor_id: @sensor.id)&.group_by { |point| point['sensor_name'] } if @current_company.connected_factory
      @sorted_energy_consumptions_datapoints = Machine.new.calculate_consumed_electricity(date_since, date_till, sensor_id: @sensor.id)
      ot_flow = Timeseries::OtFlow.new(@current_company.subdomain)
      @flow_points = ot_flow.where_data(date_since, date_till, id: @sensor.reference) if @current_company.connected_factory
    end

    def new
      @type = params[:type]
      @sensor = Sensor.new(type: @type)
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
      @type = params[:type] || @sensor.type
    end

    def update
      @sensor = Sensor.find(params[:id])
      @type = params[:type] || @sensor.type
      if @sensor.update(sensor_params)
        redirect_to sensor_path
      else
        render :edit, status: :unprocessable_entity
      end
    end

    private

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
        # Default permitted attributes for the parent class
        params.require(:sensor).permit(:name, :reference, :machine_id, :uuid, :type, :sensor_type, :status, :unit)
      end
    end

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
