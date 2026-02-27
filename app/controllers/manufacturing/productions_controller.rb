module Manufacturing
  class ProductionsController < ManufacturingController
    before_action :set_paper_trail_whodunnit
    before_action :find_production, only: %i[show edit update destroy add_quality_control_production quality_check_report generate_pdf generate_excel form_control_agent create_form_control_agent create_form_production_report_validation edit_quality_check_report traceability]
    before_action :set_since_till_params
    before_action :decorate_production, only: %i[show edit update]
    before_action :production_custom_properties, only: %i[new create show edit update]
    before_action :find_quality_check, only: %i[form_control_agent create_form_control_agent]
    before_action :set_quality_check_report_data, only: %i[quality_check_report edit_quality_check_report]
    before_action :set_previous_productions, only: %i[show generate_pdf]

    def index
      current_tab = params[:tab].presence || session[:productions_tab] || 'all'
      current_tab = 'all' if current_tab == 'all'
      session[:productions_tab] = current_tab

      @productions = Production.includes(:product, { operation: :product }, :quality_checks, :user, :machine, :workorder, { sub_productions: :product }, { order: :customer }).order(id: :desc).filtred_params(params)

      @productions = @productions.where(user: current_user) if current_user.has_role?(:production)

      @productions = case current_tab
                     when 'internal'
                       @productions.left_joins(:workorder).where(workorders: { internal: true }).or(@productions.where(workorder_id: nil))
                     when 'external'
                       @productions.joins(:workorder).where(workorders: { internal: false })
                     else
                       @productions.left_joins(:workorder)
                     end

      # Pagination
      @productions = @productions.paginate(page: params[:page], per_page: 100)

      # Compteurs onglets (sans filtres, juste pour l’affichage)
      @open_internal_productions_workorders = Production.left_joins(:workorder).where(workorders: { internal: true }).or(Production.where(workorder_id: nil))
      @open_external_productions_workorders = Production.joins(:workorder).where(workorders: { internal: false })
      @all_productions_count = Production.count

      # Onglet actif partagé avec la vue
      @current_tab = current_tab
    end

    def quality_check_report; end

    def edit_quality_check_report; end

    def update_quality_check
      quality_check = QualityCheck.find(params[:id])

      case params[:action_type]
      when 'reject'

        quality_check.update(conform: false)
      when 'validate'
        quality_check.update(conform: true)
      when 'update_note'
        quality_check.update(note: params[:note])
      when 'update_value'
        quality_check.update(value: params[:value])
      when 'update_date_time'
        quality_check.update(dateTime: params[:dateTime])
      end

      redirect_to request.referer
    end

    def form_control_agent; end

    def create_form_control_agent
      if @quality_check.update_all(quality_check_params.to_h)
        if params[:validate_button]
          @quality_check.update(status: 1)
        elsif params[:reject_button]
          @quality_check.update(status: 0)
        end
        redirect_to action: :show
      else
        redirect_to action: :form_control_agent
      end
    end

    def create_form_production_report_validation
      if @production.update_columns(validation_agent_id: production_params[:validation_agent_id], comment: production_params[:comment])
        if params[:validate_button]
          @production.update(report_status: 1)
        elsif params[:reject_button]
          @production.update(report_status: 0)
        end
        redirect_to action: :show
      else
        redirect_to action: :form_production_report_validation
      end
    end

    def deleted_productions
      @deleted_productions = PaperTrail::Version.where(item_type: 'Production', event: 'destroy')
      @productions = @deleted_productions.map(&:reify)
    end

    def deleted_production
      version = PaperTrail::Version.find(params[:version_id])
      @production = version.reify
      @versions = @production.versions.includes(:item)
    end

    def history_production
      @production = Production.find(params[:id])
      @versions = @production.versions.includes(:item).reverse
    end

    def show
      @downtimes = @production.downtimes.paginate(page: params[:page], per_page: 100)
      ot_sensor = Timeseries::OtSensor.new(@current_company.subdomain)
      @sensors = @production.machine.sensors.map { |sensor| ot_sensor.where_production(@production, id: sensor.reference)&.group_by { |point| point['id'] }&.compact } if @current_company.connected_factory
      @sorted_energy_consumptions_datapoints = @production.calculate_consumed_electricity
      @productions = Production.includes(:product, :user, :machine, order: :customer).where(workorder_id: @production.workorder_id).order(id: :desc).filtred_params(params)
      @quality_check = QualityCheck.find_by(production_id: @production)
      @sub_productions = @production.sub_productions
      @full_name_validation_agent = User.find_by(id: @production.validation_agent_id)&.full_name
      quality_operation = Operation.where(operation_type: 'quality_control', bom_id: @production.bom_id, step: 0).first
      quality_operation ||= Operation.where(operation_type: 'quality_control', production_operation_id: @production.operation_id).first
      @op_quality_control = OperationQualityControl.where(operation_id: quality_operation&.id)
      @consumed_articles_custom_properties = CustomProperty.where(related_model: 'ConsumedArticle')
      return unless @current_company.connected_factory

      ot_flow = Timeseries::OtFlow.new(@current_company.subdomain)
      @flow_points = @production&.machine&.flow_sensors&.map do |flow_sensor|
        [flow_sensor, ot_flow.where_production(@production, id: flow_sensor.reference)]
      end

      ot_counter = Timeseries::OtCount.new(@current_company.subdomain)
      data_points = ot_counter.where_production(@production)

      return unless data_points

      grouped_data_points = data_points.group_by { |point| point['sensor_id'] }
      @counter_points = grouped_data_points.map do |sensor_id, points|
        speeds = calculate_speeds(points)
        sensor = Sensor.find(sensor_id)
        { sensor: sensor, data: speeds }
      end
    end

    def calculate_speeds(data_points)
      speeds = []
      grouped_points = data_points.group_by { |point| Time.zone.parse(point['_time']).beginning_of_minute }

      grouped_points.each do |minute, points|
        total_speed = 0
        points.sort_by! { |point| Time.zone.parse(point['_time']) }

        points.each_cons(2) do |prev, curr|
          time_diff = (Time.zone.parse(curr['_time']) - Time.zone.parse(prev['_time'])) / 60.0
          next if time_diff <= 0

          quantity_diff = (curr['_value'] - prev['_value']).abs
          speed = quantity_diff / time_diff
          total_speed += speed
        end

        average_speed = points&.size.to_i > 1 && total_speed ? total_speed / (points.size - 1) : 0
        speeds << { '_time' => minute, 'speed' => average_speed }
      end

      speeds
    end

    def user_for_paper_trail
      current_user.email
    end

    def new
      @production = CustomPropertyDecorator.new(Production.new)
      @production.order_id = params[:order_id] if params[:order_id]
      @production.machine_id = params[:machine_id] if params[:machine_id]
      @users = current_user.has_role?(:administrator) ? User.undeleted_user.production_operators : [current_user]
      @boms = []
      if params[:product_id]
        @product = Product.find(params[:product_id])
        @production.product = @product
        @boms = @product&.boms&.active_bom
        selected_bom = if @boms&.active_bom&.count&. > 1
                         @product&.default_bom
                       else
                         @boms.active_bom&.first
                       end
        @production.bom = selected_bom if @production.bom.nil?
      end

      if params[:bom_id]

        bom = Bom.find(params[:bom_id])
        @product = bom.product
        @production.product = @product
        @production.bom = bom

      end

      if params[:area_id].present?
        @area = Area.find(params[:area_id])
        @machines = Machine.undeleted_machine.where(area: @area).order(:name)
      else
        @machines = Machine.undeleted_machine.order(:name)
      end
      bom ||= @production.product&.default_bom

      return unless bom

      @production.wastes = bom&.associations&.where('wastable = true OR scrapable = true OR reusable = true')&.map do |association|
        Waste.new(product: association.component, quantity: 0, unit: association.unit, wastable: association.wastable, scrapable: association.scrapable, reusable: association.reusable)
      end

      return if @product.blank?

      @boms = @product&.boms&.active_bom if @product&.boms&.active_bom&.present?
      @selected_bom = @boms.present? && @boms.active_bom&.count.to_f > 1 ? @production.bom_id || @production.product&.default_bom&.id : @boms&.active_bom&.first&.id
    end

    def new_production_product
      @production = CustomPropertyDecorator.new(Production.new)
      product = Product.find(params[:product_id])
      @production.wastes = product.final_product_associations.where('wastable = true OR scrapable = true OR reusable = true').map do |association|
        Waste.new(product: association.component, quantity: 0, unit: association.unit, wastable: association.wastable, scrapable: association.scrapable, reusable: association.reusable)
      end
      respond_to do |format|
        format.turbo_stream
      end
    end

    def edit
      @boms = @production.product&.boms&.active_bom
      @boms = @production.operation.product.boms.active_bom if @production.operation
      @machines = Machine.undeleted_machine.order(:name)
      @operation_custom_properties = @production.operation&.custom_properties

      if params[:product_id]
        product = Product.find(params[:product_id])
        @production.product = product
        @boms = product&.boms&.active_bom if product&.boms&.active_bom&.present?
        selected_bom = if @boms&.count&. > 1
                         product&.default_bom
                       else
                         @boms.active_bom&.first
                       end
        @production.bom = selected_bom # if @production.bom.nil?
      end
      @users = current_user.has_role?(:administrator) ? User.undeleted_user.production_operators : [current_user]

      if params[:bom_id]
        bom = Bom.find(params[:bom_id])
        product = bom.product

        @production.product = product
        @production.bom = bom
        @boms = product.boms

        @production.wastes = bom.associations.where('wastable = true OR scrapable = true OR reusable = true').map do |association|
          Waste.new(
            product: association.component,
            quantity: 0,
            unit: association.unit,
            wastable: association.wastable,
            scrapable: association.scrapable,
            reusable: association.reusable
          )
        end

      else
        associations = @production.product&.default_bom&.associations&.index_by(&:component_id) || {}

        updated_wastes = @production.wastes.map do |waste|
          assoc = associations[waste.product_id]
          if assoc
            waste.wastable  = assoc.wastable
            waste.scrapable = assoc.scrapable
            waste.reusable  = assoc.reusable
          end
          waste
        end

        @production.wastes = updated_wastes
      end
      # @production.wastes.destroy if bom.associations.where('wastable = true OR scrapable = true').blank? if we change the prodct and the old product boms has wastable associations and there are not removed from the from when changing the product
    end

    def add_quality_control_production
      quality_operation = Operation.where(operation_type: 'quality_control', bom_id: @production.bom_id, step: 0).first
      quality_operation ||= Operation.where(operation_type: 'quality_control', production_operation_id: @production.operation_id).first
      @operation_quality_controls = OperationQualityControl.where(operation_id: quality_operation&.id)

      @value_count_auto_control = QualityCheck.where(note: nil, production_id: @production, control_type: '0')
      @conforming_count_auto_control = QualityCheck.where(conform: true, production_id: @production, control_type: '0')
      @non_conforming_count_auto_control = QualityCheck.where(conform: false, production_id: @production, control_type: '0')
    end

    def create_quality_control_production
      if params[:quality_check][:quantity].present?
        process_multiple_quality_checks
      else
        process_single_quality_check
      end
      redirect_to add_quality_control_production_production_path
    end

    def generate_pdf
      file_name = "Production - #{@production.batch_number} - #{@production.date.strftime('%Y-%m-%d %H:%M')}.pdf"
      pdf = ProductionPdf.new(@current_company, @production, @previous_productions)
      send_data pdf.render,
                filename: file_name,
                type: 'application/pdf',
                disposition: 'inline',
                production: @production
    end

    def generate_list_pdf
      @productions = Production.includes(:product, :machine, :order, :consumed_articles).filtred_params(params)
      file_name = "ListProduction-#{Time.zone.now.strftime('%Y-%m-%d_%H-%M-%S')}.pdf"
      pdf = ProductionsListPdf.new(@current_company, @productions, params[:since], params[:till])
      send_data pdf.render,
                filename: file_name,
                type: 'application/pdf',
                disposition: 'inline'
    end

    def generate_excel
      xlsx_data = ::ProductionXlsx.new(@production, current_company).generate
      send_data xlsx_data,
                filename: "Production-#{Time.zone.now}.xlsx",
                type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
    end

    def create
      @users = current_user.has_role?(:administrator) ? User.undeleted_user.production_operators : [current_user]
      @boms = []
      @production = CustomPropertyDecorator.new(Production.new)
      @production.assign_attributes(production_params)
      if @production.save
        if params[:redirect_to_board] == 'true'
          redirect_to production_board_path, notice: t('.notice')
        else
          redirect_to productions_path, notice: t('.notice')
        end
      else
        render :new
      end
    end

    def update
      product_id = params[:production][:product_id]
      product = Product.find_by(id: product_id)
      @production.product = product if product.present?
      @boms = @production&.product&.boms || []
      @users = current_user.has_role?(:administrator) ? User.undeleted_user.production_operators : [current_user]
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

    def traceability
      @batch = Batch.find(params[:batch_id])
      @consumed_article = ConsumedArticle.find(params[:consumed_article_id])
      @data = ConsumedArticle.recussion_batch params[:batch_id] if params[:batch_id]
    end

    private

    def find_production
      @production = Production.find(params[:id])
      @production = CustomPropertyDecorator.new(@production)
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
        :validation_agent_id,
        :comment,
        :defective_quantity,
        :workorder_id,
        :number,
        *custom_properties,
        :total_weight,
        :reference,
        :unit_weight,
        :defective_weight,
        :global_waste,
        :bom_id,
        wastes_attributes: %i[id product_id quantity unit scrap_quantiy waste_type wastable scrapable reusable],
        consumed_articles_attributes: [:id, :product_id, :quantity, :unit, *consumed_article_custom_properties],
        sub_productions_attributes: %i[id quantity defective_quantity]
      ).merge(
        duration: Production.parse_duration_to_float(params[:duration_hours].to_f, params[:duration_minutes].to_f),
        labor_time: Production.parse_duration_to_float(params[:labor_time_hours].to_f, params[:labor_time_minutes].to_f)
      )
    end

    def decorate_production
      @production = CustomPropertyDecorator.new(@production)
    end

    def custom_properties
      CustomProperty.where(related_model: 'Production').pluck(:internal_name)
    end

    def consumed_article_custom_properties
      CustomProperty.where(related_model: 'ConsumedArticle').pluck(:internal_name)
    end

    def set_since_till_params
      params[:till] = params[:till].present? ? DateTime.parse(params[:till]).end_of_day : nil
      params[:since] = params[:since].present? ? DateTime.parse(params[:since]).beginning_of_day : nil
    end

    def production_custom_properties
      @custom_properties = CustomProperty.where(related_model: 'Production')
    end

    def process_multiple_quality_checks
      quantity = params[:quality_check][:quantity].to_i
      quantity.times do
        @quality_check = QualityCheck.new(quality_check_params)
        set_conform_status
        @quality_check.dateTime = Time.zone.now
        @quality_check.save
      end
    end

    def process_single_quality_check
      @quality_check = QualityCheck.new(quality_check_params)
      set_conform_status
      @quality_check.dateTime = Time.zone.now
      @quality_check.save
    end

    def set_conform_status
      if params[:conform_button]
        @quality_check.conform = true
      elsif params[:nonconform_button]
        @quality_check.conform = false
      end
    end

    def quality_check_params
      params.require(:quality_check).permit(:dateTime, :note, :value, :conform, :machine_id, :product_id, :quality_defect_id, :user_id, :operation_id, :checkable_type, :checkable_id, :control_type, :control_agent, :comment, :production_id)
    end

    def find_quality_check
      @quality_check = QualityCheck.where(production_id: @production)
    end

    def set_quality_check_report_data
      @quality_defect = QualityDefect.find(params[:quality_defect_id])
      quality_checks = if params[:sub_prod]
                         @production.quality_checks.where(quality_defect_id: @quality_defect.id, production_id: @production.id, product_id: SubProduction.find(params[:sub_prod]).product)
                       else
                         @production.quality_checks.where(quality_defect_id: @quality_defect.id, production_id: @production.id)
                       end
      @quality_checks_conformity = quality_checks.where(value: nil).order(dateTime: :desc).paginate(page: params[:page], per_page: 50)
      @quality_checks_value = quality_checks.where(conform: nil).order(dateTime: :desc).paginate(page: params[:page], per_page: 50)

      @quality_checks_value_type = QualityCheck.where(production_id: @production.id).where.not(value: nil)
      @quality_checks_conformity_type = quality_checks.group(:conform).count.transform_keys { |k| k ? 'Conforme' : 'Non-Conforme' }

      quality_operation = Operation.where(operation_type: 'quality_control', bom_id: @production.bom_id, step: 0).first
      quality_operation ||= Operation.where(operation_type: 'quality_control', production_operation_id: @production.operation_id).first
      @operation_quality_control = OperationQualityControl.find_by(operation_id: quality_operation.id, quality_defect_id: @quality_defect)

      @min_value = @operation_quality_control&.v_min
      @max_value = @operation_quality_control&.v_max
      if @min_value && @max_value
        @conform_values_count = @quality_checks_value.where(value: @min_value..@max_value).count
        @non_conform_values_count = @quality_checks_value.size - @conform_values_count
      else
        @conform_values_count = @non_conform_values_count = 0
      end
    end

    def set_previous_productions
      step = @production.operation&.step || 0
      @previous_productions = Production
                              .includes(:operation, :product, :user, :machine, order: :customer)
                              .joins(:operation)
                              .where(workorder_id: @production.workorder_id)
                              .where('operations.step < :step OR (operations.step = :step AND productions.id < :id)', step: step, id: @production.id)
                              .order('operations.step DESC, productions.id DESC')
    end
  end
end
