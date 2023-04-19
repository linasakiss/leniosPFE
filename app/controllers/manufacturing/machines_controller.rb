module Manufacturing
  class MachinesController < ManufacturingController
    before_action :find_machine, only: %i[show edit update destroy dashboard]

    def index
      @machines = Machine.all.filtred_params(params).order(:sort)
    end

    def dashboard
      @machine_workorders = @machine.workorders
    end

    def show
      @productions = @machine.productions.where('productions.date >= ? AND productions.date <= ?', date_since, date_till).paginate(page: params[:page], per_page: 50)
      @downtimes = @machine.downtimes.where('end_datetime >= ? AND end_datetime <= ?', date_since, date_till).order(end_datetime: :desc).paginate(page: params[:page], per_page: 50)
      ot_sensor = Timeseries::OtSensor.new(@current_company.subdomain)
      @sensors = ot_sensor.where_data(date_since, date_till, machine_id: @machine.id)&.group_by { |point| point['sensor_name'] } if @current_company.connected_factory
      @sorted_energy_consumptions_datapoints = @machine.calculate_consumed_electricity(date_since, date_till, machine_id: @machine.id)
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
      else
        redirect_to @machine, alert: t('.alert')
      end
    end

    private

    def find_machine
      @machine = Machine.find(params[:id])
    end

    def machine_params
      params.require(:machine).permit(
        :name,
        :description,
        :connected,
        :downtime_threshold
      )
    end

    def date_till
      params[:till].present? ? DateTime.parse(params[:till]).end_of_day : Date.today.end_of_day
    end

    def date_since
      params[:since].present? ? DateTime.parse(params[:since]).beginning_of_day : Date.today.beginning_of_day
    end
  end
end
