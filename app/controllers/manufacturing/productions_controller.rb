module Manufacturing
  class ProductionsController < ManufacturingController
    before_action :set_paper_trail_whodunnit
    before_action :find_production, only: %i[show edit update destroy]
    before_action :set_since_till_params

    def index
      @productions =
        if current_user.has_role? :production
          Production.includes(:product, :user, :machine, order: :customer, workorder: :order).where(user: current_user).order(id: :desc).filtred_params(params).paginate(page: params[:page], per_page: 100)
        else
          Production.includes(:product, :user, :machine, order: :customer, workorder: :order).order(id: :desc).filtred_params(params).paginate(page: params[:page], per_page: 100)
        end
    end

    def show
      @downtimes = @production&.workorder_id ? Downtime.includes(:workorders).where(workorders: { id: @production&.workorder_id }).where('DATE(end_datetime) >= ? AND DATE(end_datetime) <= ?', @production.date.beginning_of_day, @production.date.end_of_day).order(end_datetime: :desc).paginate(page: params[:page], per_page: 100) : Downtime.none.paginate(page: params[:page], per_page: 100)
      ot_sensor = Timeseries::OtSensor.new(@current_company.subdomain)
      @sensors = ot_sensor.where_production(@production, machine_id: @production.machine_id)&.group_by { |point| point['sensor_name'] } if @current_company.connected_factory
      ot_energy = Timeseries::OtEnergy.new(@current_company.subdomain)
      @energy_datapoints = ot_energy.where_consommation(@production, machine_id: @production.machine_id)&.group_by { |point| point['name'] } if @current_company.connected_factory
      sorted_energy_datapoints = @energy_datapoints&.each_with_object({}) do |object, hash|
        hash[object[0]] = object[1].map { |energy_datapoint| [Time.zone.parse(energy_datapoint['_time']).to_s, energy_datapoint['_value'], energy_datapoint['unit']] }.sort_by { |timestamp, _value| timestamp }
      end
      @sorted_energy_consumptions_datapoints = sorted_energy_datapoints&.each_with_object({}) do |object, hash|
        hash[object[0]] = object[1].each_with_index.map do |energy_datapoint, index|
          if index.zero?
            nil
          else
            diff = object[1][index][1] - object[1][index - 1][1]
            if diff.positive?
              [energy_datapoint[0], diff, energy_datapoint[2]]
            else
              [energy_datapoint[0], object[1][index][1], energy_datapoint[2]]
            end
          end
        end.compact
      end
    end

    def user_for_paper_trail
      current_user.email
    end

    def new
      @production = Production.new
      @production.order_id = params[:order_id] if params[:order_id]
    end

    def edit; end

    def create
      @production = Production.new(production_params)
      if @production.save
        if @production.workorder
          @production.workorder.complete? ? @production.workorder.completed! : @production.workorder.pending!
        end
        redirect_to productions_path, notice: t('.notice')
      else
        render :new, alert: t('.alert')
      end
    end

    def update
      product = Product.find_by(name: params['product_name'])
      @production.product = product if product.present?
      if @production.update(production_params)
        redirect_to @production, notice: t('.notice')
      else
        render 'edit', alert: t('.alert')
      end
    end

    def destroy
      if @production.destroy
        return redirect_to_back(fallback_location: productions_path, notice: t('.notice')) unless %r{productions/\d+}.match?(request.headers['HTTP_REFERER'])

        redirect_to productions_path, notice: t('.notice')
      else
        redirect_to @production, alert: t('.alert')
      end
    end

    private

    def find_production
      @production = Production.find(params[:id])
    end

    def production_params
      params.require(:production).permit(
        :quantity,
        :product_id,
        :user_id,
        :company_id,
        :order_id,
        :machine_id,
        :date,
        :defective_quantity,
        :workorder_id,
        :number,
        :total_weight,
        :unit_weight,
        wastes_attributes: %i[id product_id quantity unit scrap_quantiy],
        consumed_articles_attributes: %i[id product_id quantity unit]
      ).merge(
        duration: Production.parse_duration_to_float(params[:duration_hours].to_f, params[:duration_minutes].to_f),
        labor_time: Production.parse_duration_to_float(params[:labor_time_hours].to_f, params[:labor_time_minutes].to_f)
      )
    end

    def set_since_till_params
      params[:till] = params[:till].present? ? DateTime.parse(params[:till]).end_of_day : nil
      params[:since] = params[:since].present? ? DateTime.parse(params[:since]).beginning_of_day : nil
    end
  end
end
