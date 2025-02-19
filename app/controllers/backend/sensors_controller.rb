module Backend
  class SensorsController < BackendController
    before_action :set_since_till_params, :set_machines

    def index
      @sensors = Sensor.includes(:machine).all.filtred_params(params).order(:id)
    end

    def show
      @sensor = Sensor.find(params[:id])
      ot_sensor = Timeseries::OtSensor.new(@current_company.subdomain)
      @sensor_data = ot_sensor.where_data(date_since, date_till, id: @sensor.reference) if @current_company.connected_factory
      @sorted_energy_consumptions_datapoints = Machine.new.calculate_consumed_electricity(date_since, date_till, sensor_id: @sensor.id)
      ot_flow = Timeseries::OtFlow.new(@current_company.subdomain)
      @flow_points = ot_flow.where_data(date_since, date_till, id: @sensor.reference) if @current_company.connected_factory
      ot_counter = Timeseries::OtCount.new(@current_company.subdomain)
      @counter_points = ot_counter.where_data(date_since, date_till)&.group_by { |data_point| data_point['sensor_id'] }&.transform_values { |data_points| calculate_speeds(data_points) }
      alert = @sensor.alerts&.first
      return unless alert

      @min_value = alert.min_value
      @max_value = alert.max_value
    end

    def calculate_speeds(data_points)
      speeds = []
      grouped_points = data_points.group_by { |point| Time.zone.parse(point['_time']).beginning_of_hour }

      grouped_points.each do |hour, points|
        total_speed = 0
        points.sort_by! { |point| Time.zone.parse(point['_time']) }

        points.each_cons(2) do |prev, curr|
          time_diff = (Time.zone.parse(curr['_time']) - Time.zone.parse(prev['_time'])) / 3600.0
          next if time_diff <= 0

          quantity_diff = (curr['_value'] - prev['_value']).abs
          speed = quantity_diff / time_diff
          total_speed += speed
        end

        average_speed = points&.size.to_i > 1 && total_speed ? total_speed / (points.size - 1) : 0
        speeds << { '_time' => hour, 'speed' => average_speed }
      end

      speeds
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
        params.require(:energy).permit(:name, :reference, :machine_id, :uuid, :type, :sensor_type, :status, :unit, :cost_per_unit)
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
