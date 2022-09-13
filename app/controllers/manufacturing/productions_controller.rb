module Manufacturing
  class ProductionsController < ManufacturingController
    before_action :set_paper_trail_whodunnit
    before_action :find_production, only: %i[show edit update destroy]
    before_action :set_since_till_params

    def index
      @productions = Production.includes(:product, :user, :machine, order: :customer, workorder: :order).order(id: :desc).filtred_params(params).paginate(page: params[:page], per_page: 50)
    end

    def show
      ot = Timeseries::OtSensor.new(@current_company.subdomain)
      @sensors = ot.where_production(@production, machine_id: @production.machine_id).group_by { |point| point['sensor_name'] } if @current_company.connected_factory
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
        :weight,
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
