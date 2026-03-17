module Manufacturing
  class OperatorViewsController < ManufacturingController
    include ProductionsHelper
    before_action :check_access, :set_machine
    before_action :set_workorder, only: %i[new_production to_production to_pending new_production_increment]
    before_action :find_production, only: %i[edit_open_production update_open_production edit_production update_production]
    before_action :production_custom_properties, except: %i[edit_open_downtime update_open_downtime to_production to_pending]

    def show
      initialize_instance_variables
      preload_machine_associations
      prepare_workorder_data
      prepare_operator_related_data
      prepare_downtime_related_data
      prepare_operator_allocation_data
    end

    def downtimes_form
      active_downtime = @machine.downtimes.find_by(status: :active)
      if active_downtime.nil?
        Downtime.create(status: :active, duration: 0.001, end_datetime: Time.zone.now, machine_id: @machine.id)
        @initial_duration = 0
      else
        @initial_duration = (Time.zone.now - active_downtime.end_datetime) * 1000
      end
      @downtime = @machine.downtimes.new
      @downtime_category = DowntimeCategory.find(params[:downtime_category_id]) if params[:downtime_category_id]
      @origin_path = params[:origin_path]
      @users = current_user.has_role?(:administrator) ? User.undeleted_user.production_operators : [current_user]
      render 'downtimes_form'
    end

    def create_quality
      if params[:quality_check][:user_id].blank?
        flash[:error] = I18n.t('collaborator_missing')
      elsif params[:quality_check][:quantity].present?
        process_multiple_quality_checks
      else
        process_single_quality_check
      end
      redirect_to action: :show
    end

    def quality_check_report
      @quality_defect = QualityDefect.find(params[:quality_defect_id])
      @operation_quality_control = OperationQualityControl.find_by(operation_id: params[:operation_id], quality_defect_id: @quality_defect)
      @product_name = Workorder.find(params[:checkable]).product.name
      @report_quality_check = QualityCheck.where(machine_id: params[:machine_id], checkable: params[:checkable], quality_defect_id: params[:quality_defect_id], production_id: nil, control_type: '0').order(created_at: :desc).includes(:user).paginate(page: params[:page], per_page: 50)
    end

    def add_packaging
      packaging = Packaging.find(params[:packaging_id]) if params[:packaging_id]
      machine = Machine.find(params[:machine_id])
      printer = machine&.printer
      production_ids = params[:production_ids]
      productions = Production.where(id: production_ids)
      quantity = productions&.sum(:quantity) || packaging&.quantity
      product_id = productions&.last&.product_id || productions&.pluck(:product_id)&.compact&.last || productions&.last&.bom&.product_id || packaging&.product&.id
      @batch = Batch.new(quantity: quantity, product_id: product_id, number: Batch.number_from_id, printer_id: printer&.id, production_ids: production_ids, production_date: productions&.last&.date)
      if @batch.save!
        productions.each do |production|
          create_default_warehouse_transaction(@batch, packaging, production)
        end
        if params[:back_url]
          redirect_to print_qr_batch_path(@batch, back_url: params[:back_url]), notice: t('.notice')
        else
          redirect_to batch_path(@batch), notice: t('.notice')
        end
      else
        render :new
      end
    end

    def edit_open_production
      @production.user = current_user
      @workorders = @machine.workorders
      @users = current_user.has_role?(:administrator) ? User.undeleted_user.production_operators : [current_user]
    end

    def update_open_production
      Production.transaction do
        @production.assign_attributes(production_params)
        @production.product_id = @production.workorder.product_id
        @production.user = current_user
        @production.complete!

        if @production.save
          redirect_to operator_view_path(@machine), notice: t('.success')
        end
      end
    end

    def edit_open_downtime
      @downtime = Downtime.find(params[:downtime_id])
      @downtime.user = current_user
      @users = current_user.has_role?(:administrator) ? User.undeleted_user.production_operators : [current_user]
      @downtime_issues = DowntimeIssue.all.order(sort: :asc)
    end

    def update_open_downtime
      @downtime = Downtime.find(params[:downtime_id])
      @downtime.update(open_downtime_params)
      @downtime.complete!
      @downtime.save
      redirect_to operator_view_path(@machine), notice: t('.success')
    end

    def edit_production
      updated_wastes = @production.wastes.map do |waste|
        assoc = @production.workorder.product.default_bom.associations.find_by(component_id: waste.product_id)
        if assoc
          waste.wastable = assoc.wastable
          waste.scrapable = assoc.scrapable
          waste.reusable = assoc.reusable
        end
        waste
      end
      @production.wastes = updated_wastes
      @operation_custom_properties = @production.operation.custom_properties if @production.operation
    end

    def update_production
      if @production.update(production_params)
        redirect_to operator_view_path(@machine), notice: t('.success')
      else
        redirect_to operator_view_path(@machine), alert: @production.errors.full_messages
      end
    end

    def new_global_production
      @workorders = @machine.workorders.where(status: 'production').includes(:product, :order)
      @production = CustomPropertyDecorator.new(Production.new)
      @origin_path = params[:origin_path]
      @machines = Machine.undeleted_machine
      @users = current_user.has_role?(:administrator) ? User.undeleted_user.production_operators : [current_user]
      @user = User.undeleted_user.find(params[:user_id]) if params[:user_id]
      @production.user = @user
    end

    def add_global_production
      production = CustomPropertyDecorator.new(Production.new)
      production.assign_attributes(production_params)
      production.update(type: 'global')
      if production.save
        redirect_to operator_view_path(@machine), notice: t('.success')
      else
        redirect_to operator_view_path(@machine), alert: production.errors.full_messages.join(' | ')
      end
    end

    def new_production
      @production = CustomPropertyDecorator.new(Production.new)
      @production = CustomPropertyDecorator.new(@production)
      @current_operation = Operation.find(@workorder.current_operation_id) if @workorder.current_operation_id
      @origin_path = params[:origin_path]
      @machines = Machine.undeleted_machine
      @users = current_user.has_role?(:administrator) ? User.undeleted_user.production_operators : [current_user]
      @user = User.undeleted_user.find(params[:user_id]) if params[:user_id]
      @production.user = @user
      @boms = @workorder.product&.boms&.active_bom
      @selected_bom = if @workorder.bom
                        @workorder.bom
                      elsif @boms&.active_bom&.count&. == 1
                        @boms.active_bom&.first
                      else
                        @workorder.product&.default_bom
                      end
      @production.bom = @selected_bom if @production.bom.nil?

      if params[:bom_id]

        bom = Bom.find(params[:bom_id])
        product = bom.product
        @production.product = product
        @production.bom = bom
        @production.user = @user
        @boms = product.boms.active_bom
      end

      if params[:operation_id]
        @current_operation = Operation.find(params[:operation_id])
      end

      if @current_operation.nil? && @production.bom&.operations&.where&.not(operation_type: 'quality_control')&.count == 1
        @current_operation = @production.bom&.operations&.where&.not(operation_type: 'quality_control')&.first
      end

      if @current_operation
        @current_operation&.operation_associations&.each { |operation_association| @production.sub_productions << SubProduction.new(product_id: operation_association.product_id, quantity: 0, operation_id: operation_association.operation_id, unit: operation_association.unit) }
        @sub_production_products = @current_operation.operation_associations.map(&:product)
        @sub_production_units = @current_operation.operation_associations.map(&:unit)
        @operation_custom_properties = @current_operation.custom_properties
      end
      if params[:next_operation_id].present?
        @operation = Operation.find(params[:next_operation_id])
        @machines = @operation.machines.presence || Machine.undeleted_machine
      else
        @machines = @current_operation&.next_operation&.machines&.undeleted_machine.presence || Machine.undeleted_machine
      end
      bom ||= @selected_bom
      return unless bom

      associations = bom.associations
      if @current_operation && bom.associations.any? { |association| association.operation_id.present? }
        associations = associations.where(operation_id: @current_operation)
      end
      associations.where('wastable = true OR scrapable = true OR reusable = true').each { |association| @production.wastes << Waste.new(product: association.component, quantity: 0, unit: association.unit, wastable: association.wastable, scrapable: association.scrapable, reusable: association.reusable) }
      associations.where(variable_consumption: true).each { |association| @production.consumed_articles << ConsumedArticle.new(product: association.component, quantity: nil, scrap_rate: 0, unit: association.unit, cost: 0) }
    end

    def submit_downtime_timer_form
      @downtime = @machine.downtimes.where(status: :active).last
      unless @downtime
        return redirect_to operator_view_path(@machine), alert: t('.no_active_downtime')
      end

      @downtime.update(downtime_params)
      hours, minutes = params[:downtime][:duration]&.split(':')&.map(&:to_i)
      if hours && minutes
        total_duration = hours + (minutes.to_f / 60.0)
        @downtime.update(duration: total_duration, status: :complete)
        @downtime.associate_workorders
      end
      if @downtime.save
        return redirect_to params[:back_url], notice: t('.notice') if params[:back_url].present?

        redirect_to operator_view_path(@machine), notice: t('.notice')
      else
        return redirect_to params[:back_url], alert: @downtime.errors.full_messages.join(', ') if params[:back_url].present?

        redirect_to operator_view_path(@machine), alert: @downtime.errors.full_messages.join(', ')
      end
    end

    def downtime_params
      params.require(:downtime).permit(:downtime_category_id, :parent_downtime_id, :child_downtime_id, :downtime_issue_id, :planned, :end_datetime, :user_id, :note, workorder_ids: []).merge(
        duration: Downtime.parse_duration_to_float(params[:duration_hours].to_f, params[:duration_minutes].to_f),
        origin: params[:downtime][:origin]
      )
    end

    def add_production
      production = CustomPropertyDecorator.new(Production.new)
      production.assign_attributes(production_params.except(:next_operation_id, :next_machine_id))

      if production.save
        wo = Workorder.find(production_params[:workorder_id])
        wo.update_column(:user_id, nil)
        if production_params[:next_operation_id].present? && production_params[:next_machine_id].present?
          current_data = wo.data
          current_data['current_operation_id'] = production_params[:next_operation_id]
          wo.update_columns(machine_id: production_params[:next_machine_id], data: current_data)
        end
        if production_params[:next_operation_id].present? && production_params[:next_machine_id].present?
          redirect_to production_board_path(@machine), notice: t('.success')
        else
          redirect_to operator_view_path(@machine), notice: t('.success')
        end
      else
        redirect_to operator_view_path(@machine), alert: production.errors.full_messages.join(' | ')
      end
    end

    def to_production
      @workorder.production!
      @workorder.estimate_finish_datetime!

      referer = URI.parse(request.referer || '')

      if referer.path == '/workorders' || referer.query&.include?('set_production_board_display=list')
        redirect_to production_board_path(status: params[:status], area_id: params[:area_id])
      else
        redirect_to operator_view_path
      end
    end

    def to_pending
      @workorder.pending!
      redirect_to operator_view_path
    end

    def new_production_increment
      @production = CustomPropertyDecorator.new(Production.new)
      @packagings = @workorder.product.packagings
      @users = current_user.has_role?(:administrator) ? User.undeleted_user.production_operators : [current_user]
      @user = User.undeleted_user.find(params[:user_id]) if params[:user_id]
      @production.user = @user
      return unless params[:quantity_type]

      @quantity_type = params[:quantity_type]
    end

    def create_production_increment
      @production = CustomPropertyDecorator.new(Production.new)
      @production.assign_attributes(production_params)
      @production.operation = @production.workorder&.current_operation if @production.workorder&.current_operation
      @production.save
      redirect_to operator_view_path
    end

    def close_production_increment
      @production = Production.find(params[:production_id])
      return unless @production

      duration = @production.duration + (Time.zone.now - @production.date) / 3600
      @production.update(status: :complete, duration: duration, date: Time.zone.now)
      redirect_to operator_view_path
    end

    def update_production_increment
      @production = Production.find(params[:production_id])
      duration = @production.duration + (Time.zone.now - @production.date) / 3600
      if @production.quantity_type == 'Packaging'
        new_packaging_quantity = params.dig(:workorder, :packaging_quantity).to_f
        @production.update(
          packaging_quantity: new_packaging_quantity,
          quantity: new_packaging_quantity * @production.packaging.quantity,
          duration: duration,
          date: Time.zone.now
        )
      elsif @production.quantity_type == 'Piece'
        new_quantity = params.dig(:workorder, :quantity).to_f
        @production.update(quantity: new_quantity, date: Time.zone.now)
      end
      respond_to do |format|
        format.json { render json: { success: true, new_quantity: @production.quantity, new_packaging_quantity: @production.packaging_quantity } }
        format.html { redirect_to operator_view_path }
      end
    end

    def update_production_decriment
      @production = Production.find(params[:production_id])
      duration = @production.duration + (Time.zone.now - @production.date) / 3600

      if @production.quantity_type == 'Packaging'
        new_packaging_quantity = @production.packaging_quantity - 1
        @production.update(packaging_quantity: new_packaging_quantity, quantity: new_packaging_quantity * @production.packaging.quantity, duration: duration, date: Time.zone.now)
      elsif @production.quantity_type == 'Piece'
        @production.update(quantity: @production.quantity - 1, duration: duration, date: Time.zone.now)
      end
      redirect_to operator_view_path
    end

    private

    def initialize_instance_variables
      @op_qualities_by_workorder = {}
      @produced_percentage = {}
      @workorder_color_class = {}
      @show_operations_progress_bar = {}
      @image_url = {}
      @planned_quantity = {}
      @last_production = {}
      @quantity_type = {}
      @stopping_status = {}
      @remaining_quantity_alert = {}
      @current_operation = {}
      @to_pending_operator_view_path = {}
      @new_production_operator_view_path = {}
      @workorder_iteration_path = {}
      @add_batches_path = {}
      @preview_pdf_path = {}
      @bom = {}
      @last_increment = {}
      @quality_rate = {}
      @conforming_count = Hash.new { |hash, key| hash[key] = {} }
      @non_conforming_count = Hash.new { |hash, key| hash[key] = {} }
      @value_count = Hash.new { |hash, key| hash[key] = {} }
    end

    def preload_machine_associations
      @active_downtime = @machine.downtimes.find_by(status: :active)
      @production_workorders = Workorder.includes(:bom, :user, :productions, { order: :customer }, product: [:picture_attachment, { operations: :document_attachment }, { boms: :operations }]).where(machine_id: @machine.id, status: %w[production stopping])
      @pending_workorders = Workorder.includes(:user, { order: :customer }, :product, :machine).where(machine_id: @machine.id, status: 'pending')
    end

    def prepare_workorder_data
      @production_workorders.each do |work|
        valid_boms = work.product.boms.select { |bom| bom.deleted == false }
        default_bom = valid_boms.find { |bom| bom.status == 'active_default' } || valid_boms.find { |bom| bom.status == 'active' }
        prepare_workorder_quality_data(work, default_bom)
        prepare_workorder_quality_rate(work) if @current_company.operator_view_quality_rate
        extract_paths_for_workorder(work, @machine, default_bom)
        prepare_workorder_visuals(work, default_bom)
        prepare_workorder_paths(work)
        prepare_workorder_alerts(work)
      end
    end

    def extract_paths_for_workorder(work, _machine, bom)
      @preview_pdf_path[work.id] = preview_pdf_product_bom_operation_path(work.product, bom, work.product.default_operation) if work.product.default_operation&.document&.attached?
    end

    def prepare_workorder_quality_data(work, default_bom)
      workorder_operations = default_bom&.operations&.includes(:document_attachment)&.select { |operation| operation.operation_type == 'quality_control' }
      return if workorder_operations.blank?

      step_zero_operation = workorder_operations.find { |op| op.step.zero? }
      if step_zero_operation
        @op_qualities_by_workorder[work.id] = step_zero_operation.operation_quality_controls.includes(:quality_defect)
      else
        workorder_operations.each do |operation_quality|
          if operation_quality.production_operation_id == work.current_operation_id && !operation_quality.production_operation_id.nil?
            @op_qualities_by_workorder[work.id] = operation_quality.operation_quality_controls.includes(:quality_defect)
          end
        end
      end

      @op_qualities_by_workorder[work.id]&.each do |item|
        quality_defect_counts(work, item)
      end
    end

    def quality_defect_counts(work, item)
      item_id = item.quality_defect.id
      workorder_id = work.id

      if item.quality_defect.quality_defect_type == 'conformity'
        @conforming_count[workorder_id][item_id] = count_quality_checks(item, work, conform: true)
        @non_conforming_count[workorder_id][item_id] = count_quality_checks(item, work, conform: false)
      elsif item.quality_defect.quality_defect_type == 'value'
        @value_count[workorder_id][item_id] = count_quality_checks(item, work, note: nil)
      end
    end

    def count_quality_checks(item, work, conditions)
      item.quality_defect.quality_checks.where(conditions.merge(production_id: nil, checkable: work, control_type: '0')).count
    end

    def prepare_workorder_paths(work)
      @to_pending_operator_view_path[work.id] = to_pending_operator_view_path(@machine, work)
      @new_production_operator_view_path[work.id] = new_production_operator_view_path(@machine, work, origin_path: operator_view_path(@machine))
      @workorder_iteration_path[work.id] = if @current_company.workorder_iteration_feature
                                             workorder_iteration_manufacturing_workorder_path(work)
                                           else
                                             production_operator_scanner_manufacturing_workorder_path(work)
                                           end
      @add_batches_path[work.id] = add_batches_manufacturing_workorder_path(work, machine_id: @machine.id) if @current_company.tracaebility_feature
    end

    def prepare_workorder_visuals(work, default_bom)
      @produced_percentage[work.id] = work.produced_quantity.percent_of(work.quantity).round
      @workorder_color_class[work.id] = workorder_status_to_color(work.status)
      operations_count = default_bom&.operations&.reject { |op| op.operation_type == 'quality_control' }&.count.to_f || 0
      @show_operations_progress_bar[work.id] = operations_count > 1 && !work.completed?
      quality_control_ops = default_bom&.operations&.select { |op| op.operation_type == 'quality_control' && op.step == '0' } || []
      @current_operation[work.id] = default_bom && operations_count <= 1 && quality_control_ops.empty?
      @image_url[work.id] = url_for(work.product.picture) if work.product.picture.attached?
      @bom[work.id] = work.bom || default_bom
      return unless @show_operations_progress_bar[work.id]

      @bom_operations = @bom.transform_values do |_bom|
        operations = work.current_operation&.neighbor_operations&.reject { |op| op.operation_type == 'quality_control' } || []
        operations.map do |operation|
          {
            id: operation.id,
            name: operation.name,
            produced_percentage: work.produced_operations.fetch(operation.id.to_s, 0).percent_of(work.quantity).round,
            bg_color: work.quantity <= work.produced_operations.fetch(operation.id.to_s, 0) ? 'bg-gray-500' : "bg-#{workorder_status_to_color(work.status)}-400",
            progress_width: work.produced_operations.fetch(operation.id.to_s, 0).percent_of(work.quantity),
            is_current: operation.id == work.current_operation_id
          }
        end.reverse
      end
    end

    def prepare_workorder_alerts(work)
      @planned_quantity[work.id] = work.planned_quantity.presence || work.remaining
      @stopping_status[work.id] = work.stopping?
      prepare_remaining_quantity_alerts(work) if @current_company.operator_view_increment_feature
    end

    def prepare_remaining_quantity_alerts(work)
      @last_production[work.id] = Production.where(machine_id: @machine.id, workorder_id: work.id, status: 2).where('date > ?', Time.zone.today.beginning_of_day - 3.hours).last
      @quantity_type[work.id] = @last_production[work.id]&.quantity_type
      @last_increment[work.id] = {
        packaging: work.productions.where(quantity_type: 'Packaging', status: 0).order(created_at: :desc).first,
        piece: work.productions.where(quantity_type: 'Piece', status: 0).order(created_at: :desc).first
      }
      @remaining_quantity_alert[work.id] = (@quantity_type[work.id] == 'Packaging' && @last_production[work.id]&.packaging&.quantity.to_f >= work.remaining_quantity.to_f) ||
                                           (@quantity_type[work.id] == 'Piece' && work.remaining_quantity.to_i == 1)
    end

    def prepare_workorder_quality_rate(work)
      total_quantity = work.productions.sum(:quality).to_f
      count_prod = work.productions.count

      @quality_rate[work.id] = total_quantity / count_prod
    end

    def prepare_operator_related_data
      @users = current_user.has_role?(:administrator) ? User.undeleted_user.production_operators : [current_user]
      prepare_oee_data if @current_company.operator_view_production_performances
    end

    def prepare_oee_data
      @oee = Rails.cache.fetch("oee_calculation_#{@machine.id}", expires_in: 5.minutes) do
        Oee::Calculation.new(@current_company, @machine, oee_params, productions: @machine.productions, downtimes: @machine.downtimes)
      end
    end

    def prepare_downtime_related_data
      @has_downtime_categories = DowntimeCategory.exists?
      @can_add_global_production = @machine.add_global_production && @machine.workorders.in_production.count >= 2
      @downtime_categories = @machine.area&.downtime_categories if @machine.add_downtime_category
      @can_add_chrono_downtime = @machine.add_chrono_downtime
      @can_add_downtime = @machine.add_downtime
      @open_productions = @machine.productions&.open&.order(:date)
      @open_downtimes = @machine.downtimes&.open&.order(end_datetime: :asc)
      @downtime_categories = @machine.area&.downtime_categories || @downtimes_categories if @open_productions.present?
      prepare_downtime_paths
    end

    def prepare_downtime_paths
      @new_downtime_category_path = ->(downtime_category_id) { new_downtime_category_downtime_path(downtime_category_id, machine_id: @machine.id, origin_path: operator_view_path(@machine)) } if @downtime_categories.present?
      @downtimes_form_path = downtimes_form_operator_view_path(@machine, origin_path: operator_view_path(@machine))
      @new_machine_downtime_path = new_machine_downtime_path(@machine, origin_path: operator_view_path(@machine))
      @recent_productions = @machine.productions.active.recent.order(date: :asc).includes(:user, :operation, :product)
      @recent_downtimes = @machine.downtimes.complete.recent.includes(:downtime_category, :downtime_issue, :user)
    end

    def prepare_operator_allocation_data
      @operator_allocations = @machine.current_operator_allocations.includes(:operator).each_slice(6).to_a
    end

    def check_access
      return redirect_to production_board_path, alert: 'Permission Denied !' unless @current_company.manufacturing_operator_view_feature
    end

    def set_machine
      @machine = Machine.find(params[:machine_id])
      @area = @machine.area
    end

    def set_workorder
      @workorder = @machine.workorders.find(params[:workorder_id])
    end

    def oee_params
      if Shift.current
        {
          since: Shift.current.current_from,
          till: Shift.current.current_to
        }
      else
        {
          since: Time.zone.now.beginning_of_day,
          till: Time.zone.now.end_of_day
        }
      end
    end

    def production_params
      params_hash = params.require(:production).permit(
        :machine_id,
        :user_id,
        :order_id,
        :product_id,
        :workorder_id,
        :operation_id,
        :quantity,
        :defective_quantity,
        :weight,
        :number,
        *custom_properties,
        :total_weight,
        :unit_weight,
        :defective_weight,
        :global_waste,
        :next_operation_id,
        :next_machine_id,
        :date,
        :bom_id,
        :packaging_id,
        :status,
        :duration,
        :quantity_type,
        wastes_attributes: %i[id product_id quantity unit scrap_quantity waste_type wastable scrapable reusable],
        consumed_articles_attributes: [:id, :product_id, :quantity, :unit, *consumed_article_custom_properties],
        sub_productions_attributes: %i[id product_id quantity unit operation_id production_id defective_quantity workorder_id]
      )
      params_hash[:duration] = Production.parse_duration_to_float(params[:duration_hours].to_f, params[:duration_minutes].to_f) if params[:duration_hours] || params[:duration_minutes]
      params_hash[:labor_time] = Production.parse_duration_to_float(params[:labor_time_hours].to_f, params[:labor_time_minutes].to_f) if params[:labor_time_hours] || params[:labor_time_minutes]
      params_hash[:setup_time] = Production.parse_duration_to_float(params[:setup_time_hours].to_f, params[:setup_time_minutes].to_f) if params[:setup_time_hours] || params[:setup_time_minutes]
      params_hash
    end

    def custom_properties
      CustomProperty.where(related_model: 'Production').pluck(:internal_name)
    end

    def consumed_article_custom_properties
      CustomProperty.where(related_model: 'ConsumedArticle').pluck(:internal_name)
    end

    def production_custom_properties
      @custom_properties = CustomProperty.where(related_model: 'Production')
    end

    def find_production
      @production = Production.find(params[:production_id])
      @production = CustomPropertyDecorator.new(@production)
    end

    def open_downtime_params
      params.require(:downtime).permit(
        :downtime_issue_id,
        :user_id,
        :note,
        :planned
      )
    end

    def quality_check_params
      params.require(:quality_check).permit(:note, :value, :conform, :machine_id, :product_id, :quality_defect_id, :user_id, :operation_id, :checkable_type, :checkable_id, :control_type)
    end

    def create_default_warehouse_transaction(batch, packaging = nil, production = nil)
      return unless @current_company.add_default_warehouse_batch_transaction

      default_warehouse_id = @current_company.add_default_warehouse_batch_transaction_warehouse_id || production&.product&.default_warehouse_id || production&.bom&.product&.default_warehouse_id || packaging&.product&.default_warehouse_id
      return unless default_warehouse_id

      default_warehouse = Warehouse.find(default_warehouse_id)
      # Create the transaction
      default_warehouse.transactions.create(
        product: batch.product,
        quantity: batch.quantity,
        transaction_type: 'in',
        transactorable: current_user,
        transactionable: production,
        batch: batch,
        date: Time.zone.now,
        note: "Incoming inventory from packaging batch ##{batch.number}"
      )
    end

    def process_multiple_quality_checks
      quantity = params[:quality_check][:quantity].to_i
      return if quantity <= 0

      now = Time.zone.now

      conform_value =
        if params[:conform_button]
          true
        elsif params[:nonconform_button]
          false
        end

      records = Array.new(quantity) do
        quality_check_params.merge(
          conform: conform_value,
          dateTime: now,
          created_at: now,
          updated_at: now
        )
      end

      QualityCheck.insert_all(records)        # Refactor this method if callbacks are needed in the future.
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
  end
end
