module Manufacturing
  class MachinesController < ManufacturingController
    before_action :parse_date_params, only: %i[show sensors_value]
    before_action :find_machine, only: %i[show edit update destroy dashboard sensors_value machine_shape energy_sensor find_machine_workorders_and_last_production find_sorted_energy_datapoints workorder_panel quantity_control kpi_last_production ratio_consumed_energy_per_quantity]
    before_action :find_machine_workorders_and_last_production, only: %i[kpi_last_production ratio_consumed_energy_per_quantity energy_sensor]
    before_action :find_sorted_energy_datapoints, only: %i[ratio_consumed_energy_per_quantity energy_sensor]
    def index
      @machines = Machine.undeleted_machine.filtred_params(params).order(:sort)
    end

    def kpi_last_production
      render partial: 'manufacturing/machines/partials/kpi'
    end

    def update_default_scale
      @machine = Machine.find(params[:id])
      if @machine.update(default_scale_id: params[:machine][:default_scale_id])
        redirect_to production_operator_scanner_manufacturing_workorder_path, notice: t('Default scale updated successfully')
      else
        redirect_to production_operator_scanner_manufacturing_workorder_path, notice: t('Error updating default scale')
      end
    end

    def sensors_value
      ot_sensor = Timeseries::OtSensor.new(@current_company.subdomain)
      @sensors = ot_sensor.where_data(params[:since], params[:till], machine_id: @machine.id)&.group_by { |point| point['sensor_name'] } if @current_company.connected_factory
      render partial: 'manufacturing/machines/partials/sensors'
    end

    def quantity_control
      @last_production = @machine.productions&.last
      render partial: 'manufacturing/machines/partials/quantity_control'
    end

    def ratio_consumed_energy_per_quantity
      @sum_quantity = @last_production&.quantity
      consumed_electricity = @sorted_energy_consumptions_datapoints&.map { |_name, datapoints| datapoints&.map { |_key, value| value }&.sum&.round(3) }&.first
      @average_consumed_electricity = if consumed_electricity
                                        consumed_electricity / @last_production&.quantity
                                      else
                                        0
                                      end
      render partial: 'manufacturing/machines/partials/ratio_consumed_energy_per_quantity'
    end

    def energy_sensor
      render partial: 'manufacturing/machines/partials/energy_sensor'
    end

    def find_machine_workorders_and_last_production
      @machine_workorders = @machine.workorders
      @last_production = @machine_workorders&.where(status: 1)&.last&.productions&.last
    end

    def machine_shape
      render partial: 'manufacturing/machines/partials/machine_shape'
    end

    def workorder_panel
      @machine_workorders = @machine.workorders
      render partial: 'manufacturing/machines/partials/workorder_panel'
    end

    def find_sorted_energy_datapoints
      @sorted_energy_consumptions_datapoints = Machine.find(params[:machine_id]).calculate_consumed_electricity((@last_production.date - @last_production.duration.hours), @last_production.date, machine_id: @machine.id) if @last_production
    end

    def area
      @machine = Machine.undeleted_machine.find(params[:id])
      @area = @machine.area

      render json: @area
    end

    def dashboard; end

    def show
      @productions = @machine.productions.filtred_params(params).paginate(page: params[:page], per_page: 50).order(date: :asc)
      @downtimes = @machine.downtimes.filtred_params(params).order(end_datetime: :desc).paginate(page: params[:page], per_page: 50)
      ot_sensor = Timeseries::OtSensor.new(@current_company.subdomain)
      @sensors = @machine.sensors.map { |sensor| ot_sensor.where_data(params[:since], params[:till], id: sensor.reference)&.group_by { |point| point['id'] }&.compact } if @current_company.connected_factory
      @sorted_energy_consumptions_datapoints = @machine.calculate_consumed_electricity(params[:since], params[:till], machine_id: @machine.id)
      @events = []

      @machine.productions.filtred_params(params).each do |production|
        @events << {
          type: 'production',
          start: production.started_at,
          end: production.date,
          duration: ((production.date - production.started_at) / 3600).round(2)
        }
      end

      @machine.downtimes.micro.filtred_params(params).each do |downtime|
        @events << {
          type: 'micro-downtime',
          start: downtime.end_datetime - downtime.duration.hours,
          end: downtime.end_datetime,
          duration: downtime.duration
        }
      end

      @machine.downtimes.normal_downtime.filtred_params(params).each do |downtime|
        @events << {
          type: 'downtime',
          start: downtime.end_datetime - downtime.duration.hours,
          end: downtime.end_datetime,
          duration: downtime.duration
        }
      end

      @events.sort_by! { |e| e[:start] }

      return unless @current_company.connected_factory

      ot_flow = Timeseries::OtFlow.new(@current_company.subdomain)
      @flow_points = @machine&.flow_sensors&.map do |flow_sensor|
        [flow_sensor, ot_flow.where_data(params[:since], params[:till], id: flow_sensor.reference)]
      end
    end

    def new
      @machine = Machine.new
    end

    def edit; end

    def create
      @machine = Machine.new(machine_params)
      if @machine.save
        redirect_to machines_path, notice: t('.notice')
      else
        render 'new', alert: t('.alert')
      end
    end

    def update
      if @machine.update(machine_params)
        respond_to do |format|
          format.html { redirect_to @machine, notice: t('.notice') }
          format.js { render 'update' }
        end
      else
        render 'edit', alert: t('.alert')
      end
    end

    def destroy
      if @machine.soft_delete
        redirect_to machines_path, notice: t('.notice')
        @machine.workorders.update_all(machine_id: nil)
      else
        redirect_to @machine, alert: t('.alert')
      end
    end

    private

    def find_machine
      @machine = Machine.undeleted_machine.find(params[:id])
    end

    def machine_params
      params.require(:machine).permit(
        :name,
        :description,
        :reference,
        :connected,
        :downtime_threshold,
        :micro_downtime_threshold,
        :add_production,
        :add_downtime,
        :add_chrono_downtime,
        :add_downtime_category,
        :add_global_production,
        :share_per_hour,
        :oee,
        :ooe,
        :opening_time,
        :planned_time,
        :non_conformity_threshold
      )
    end

    def parse_date_params
      params[:till] = if params[:current]
                        Time.zone.today.end_of_day
                      else
                        params[:till].present? ? parse_till_params(:till) : Time.zone.today.end_of_day
                      end
      params[:since] = params[:since].present? ? parse_since_params(:since) : Time.zone.today.beginning_of_day
    end

    def parse_since_params(key)
      params[key] = Time.zone.parse(params[key]).beginning_of_day
    end

    def parse_till_params(key)
      params[key] = Time.zone.parse(params[key]).end_of_day
    end
  end
end
