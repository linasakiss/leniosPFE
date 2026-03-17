module Manufacturing
  class WorkordersController < ManufacturingController
    before_action :set_paper_trail_whodunnit
    before_action :set_workorder, only: %i[workorder_list_action auto_generate_subworkorders schedule_workorder create update set_workorder_to_waiting set_workorder_to_stopping show duplicate destroy close_workorder add_batches workorder_iteration assign_next_iteration assign_previous_iteration iterations]

    before_action :find_production, only: %i[edit_production update_production]

    def user_for_paper_trail
      current_user.email
    end

    def index
      if params[:set_production_board_display]
        current_user.update(production_board_display: params[:set_production_board_display])
      elsif current_user.production_board_display == 'board'
        redirect_to production_board_path(status: params[:status], area_id: params[:area_id])
      end

      workorders = Workorder.includes(:product, :machine, order: :customer)
      filters = params

      @open_internal_workorders = workorders.internal.filtred_params(filters).order(status: :asc, duedate: :desc).paginate(page: params[:page], per_page: 50)

      @open_external_workorders = workorders.external.filtred_params(filters).order(status: :asc, duedate: :desc).paginate(page: params[:page], per_page: 50)
    end

    def export_pdf
      filters = params.permit(:since, :till, :status, :area_id)

      workorders = Workorder.includes(:product, :machine, order: :customer)

      internal_workorders = workorders.internal.filtred_params(filters)
      external_workorders = workorders.external.filtred_params(filters)

      pdf = WorkordersPdf.new(internal_workorders, external_workorders, view_context, @current_company, filters)

      filename = "#{[@current_company.name.parameterize, 'workorders', ("since-#{filters[:since]}" if filters[:since].present?), ("till-#{filters[:till]}" if filters[:till].present?)].compact.join('_')}.pdf"
      send_data pdf.render, filename: filename, type: 'application/pdf', disposition: 'inline'
    end

    def export_xlsx
      filters = params.permit(:since, :till, :status, :area_id)

      workorders = Workorder.includes(:product, :machine, order: :customer)

      internal_workorders = workorders.internal.filtred_params(filters)
      external_workorders = workorders.external.filtred_params(filters)

      package = WorkordersXlsx.new(internal_workorders, external_workorders, current_company, filters).generate

      filename = "#{[current_company.name.parameterize, 'workorders', ("since-#{filters[:since]}" if filters[:since].present?), ("till-#{filters[:till]}" if filters[:till].present?)].compact.join('_')}.xlsx"
      send_data package.to_stream.read,
                filename: filename,
                type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
                disposition: 'inline'
    end

    def production_operator_scanner
      @workorder = Workorder.find(params[:id])
      @packaging = Packaging.find_by(product_id: @workorder.product_id)
      @scales = Scale.all
      @machines = Machine.undeleted_machine
      if current_company.workorder_iteration_feature?
        current_iteration = Iteration.find_by(id: @workorder.current_iteration_id)
        
        @is_first_iteration = current_iteration&.first_iteration?
        @is_last_iteration = current_iteration&.last_iteration?
      end
      @machine = @workorder.machine
      @scale = @machine&.scales&.first

      return unless params[:required_quantity]

      response = Faraday.get(@scale.url, {}, { 'Authorization' => 'Basic ZmM1Nzk0OTQtZjk1Yi00ZGQwLTk3OTktYTQ3YzliZmEwMGJiOkI3ZDFYRlc5Z2J4QTdTeXFjRm9TeXo4TEJKYUd5NG9mY3lHWnBqbXFDWThhZVh6TG5XZ1BZUWh4bGF0d1J4Ujg=' }) if @scale.url

      response_body = Oj.load(response.body)

      @scale_state = response_body['stab']
      @scale_weight = response_body['weight'].to_f
      if response_body['unit'] == 'g'
        @scale_weight /= 1000.0
      end

      @required_quantity = params[:required_quantity].to_f
      @association = Association.find(params[:association_id])
      tolerance = @association&.tolerance.to_f
      @lower_bound = @required_quantity * (1 - tolerance / 100)
      @upper_bound = @required_quantity * (1 + tolerance / 100)
      @weight_status = if @scale_weight >= @lower_bound && @scale_weight <= @upper_bound
                         true
                       else
                         false
                       end
      return if @scale_state == 'ST'

      @weight_status = false
      @scale_stable = false
    end

    def workorder_iteration
      @current_iteration_id = @workorder.current_iteration_id
      current_iteration = Iteration.find(@current_iteration_id) if @current_iteration_id
      return unless current_iteration

      @allocated_products = current_iteration.allocated_products
      @is_last_iteration = current_iteration.last_iteration?
      @is_first_iteration = current_iteration.first_iteration?
    end

    def assign_next_iteration
      current_iteration = Iteration.find(@workorder.current_iteration_id)
      next_iteration = current_iteration.next_iteration

      if next_iteration
        @workorder.update_column(:current_iteration_id, next_iteration.id)
        @is_last_iteration = next_iteration.last_iteration?
      else
        @is_last_iteration = true
      end

      redirect_to production_operator_scanner_manufacturing_workorder_path(@workorder)
    end

    def assign_previous_iteration
      current_iteration = Iteration.find(@workorder.current_iteration_id)
      previous_iteration = current_iteration.previous_iteration
      if previous_iteration
        @workorder.update_column(:current_iteration_id, previous_iteration.id)
        @is_last_iteration = previous_iteration.last_iteration?
      else
        @is_last_iteration = false
      end

      redirect_to production_operator_scanner_manufacturing_workorder_path(@workorder)
    end

    def workorder_list_action
      @users = User.undeleted_user.with_any_role(:production, :production_admin)
      @machines = Machine.undeleted_machine.order(:sort)
      @operation_machines = @machines
      @default_bom = @workorder.product.default_bom
    end

    def deleted_workorders
      @deleted_workorders = PaperTrail::Version.where(item_type: 'Workorder', event: 'destroy')
      @workorders = @deleted_workorders.map(&:reify)
    end

    def history_workorder
      @workorder = Workorder.find(params[:id])
      @versions = @workorder.versions.includes(:item).reverse
    end

    def add_batches
      @machine = Machine.find(params[:machine_id])
      @batch_group = BatchGroup.new
      @productions = Production.all.includes(:product, operation: :product).order(date: :desc)
      @packagings = @workorder.product.packagings.select(:id, :name)
      @batch_group.number ||= @batch_group.number_from_id
      @batches = Batch.where(batch_group_id: [nil, @batch_group.id]).includes(:product, :supplier).select(:id, :number, :product_id, :supplier_id, :quantity, :locked_quantity, :production_date, :expiration_date, :image_stock_source, :image_stock_time)
      @product_id = @batch_group.product_id || @workorder.product.id

      return if params[:production_ids].blank?

      # Ensure @production_ids is an array of integers
      @production_ids = params[:production_ids].split(',').map(&:to_i)
    end

    def deleted_workorder
      version = PaperTrail::Version.find(params[:version_id])
      @workorder = version.reify
      @versions = @workorder.versions.includes(:item)
    end

    def iterations
      @iterations = @workorder.iterations.includes(:allocated_products).order(id: :asc)
    end

    def production_board
      return redirect_to operator_page_path if current_user.has_role? :production

      if params[:set_production_board_display]
        current_user.update(production_board_display: params[:set_production_board_display])
      elsif current_user.production_board_display == 'list'
        redirect_to workorders_path(status: params[:status], area_id: params[:area_id])
      end

      displayed_steps = @current_company.production_display_pending_orders_in_production_board ? %w[pending production] : %w[production]

      # Pre load all necessary associations and filter in SQL
      workorders = Workorder.includes(
        { order: :customer },
        :machine,
        :user,
        :bom,
        { product: [{ picture_attachment: :blob }, :default_bom] }
      ).where(machine_id: nil, status: 'pending')

      # Filter workorders at the database level
      @open_workorders = workorders
                         .joins(:order) # Explicitly join the orders table
                         .where.not(internal: true)
                         .where(order: { step: displayed_steps })
                         .order(duedate: :asc)

      @open_internal_workorders = workorders
                                  .where(internal: true)
                                  .order(duedate: :asc)

      # Fetch the closed workorders with filtering and ordering
      @closed_workorders = Workorder.includes(
        { order: :customer },
        :machine,
        :user,
        { product: [:default_bom, { picture_attachment: :blob }] }
      ).where(status: 4)
                                    .where(updated_at: 2.weeks.ago..Time.current)
                                    .order(updated_at: :desc)
                                    .limit(15)

      # Fetch machines, users, areas, and unassigned machines
      @machines = Machine.undeleted_machine.order(:sort)
      @operation_machines = @machines
      @users = User.undeleted_user.with_any_role(:production, :production_admin)
      @areas = Area.all.order(:sort)
      @unassigned_machines = Machine.undeleted_machine.where(area_id: nil).order(:sort)

      @manufacturing_smart_planner_feature = @current_company.manufacturing_smart_planner_feature
      @show_production_notice = @current_company.production_notice.present?

      if params[:operation_id].present?
        @operation = Operation.find(params[:operation_id])
        @operation_machines = @operation.machines.undeleted_machine.presence || @machines
        @workorder = Workorder.find(params[:workorder_id])
      else
        @operation_machines = @machines
      end
    end

    def machine
      @machine = Machine.includes(:area, workorders: [{ product: %i[picture_attachment default_bom] }, { order: :customer }, :bom, :user]).find(params[:id])
      @workorders = @machine.workorders
      @productions = @machine.productions
      @downtimes = @machine.downtimes

      @recent_productions = @productions.recent.or(@productions.open).order(date: :asc)
      @active_productions = @productions.active
      @open_productions = @productions.open
      @open_downtimes = @downtimes.open.order(end_datetime: :asc)
      @complete_downtimes = @downtimes.includes(:downtime_category, :downtime_issue, :user).complete.recent

      @show_sticky_bar = @open_productions.exists? || @open_downtimes.exists? || @recent_productions.exists?
      @show_production_dropdown = @open_productions.size > 4 || @active_productions.size > 4
      @show_downtime_dropdown = @open_downtimes.size > 4
      @area_machine_count = @machine.area&.machines&.undeleted_machine&.count

      @downtime_categories = @machine.area&.downtime_categories || DowntimeCategory.all

      @manufacturing_operator_view_feature = @current_company.manufacturing_operator_view_feature

      @downtime_tooltip_data = @complete_downtimes.map do |downtime|
        {
          color: downtime.downtime_category ? 'dot-orange' : 'dot',
          tooltip: downtime.downtime_category ? "#{downtime.downtime_category.name} | #{downtime.human_readable_duration} | #{downtime.downtime_issue&.safe_name} | #{downtime&.user&.full_name}" : "#{downtime.human_readable_duration} | #{downtime.downtime_issue&.safe_name} | #{downtime&.user&.full_name}"
        }
      end

      render partial: 'machine'
    end

    def aps_board
      workorders = Workorder.includes({ order: :customer }, :machine, :user, :product).where(orders: { step: %w[production pending] }, machine_id: nil)
      @open_workorders = workorders.order('orders.duedate').external.reject(&:complete?)
      @open_internal_workorders = workorders.order('orders.duedate').internal.reject(&:complete?)
      @machines = Machine.undeleted_machine.includes({ workorders: %i[user order product productions] }).order(updated_at: :desc).all
      @users = User.undeleted_user.with_any_role(:production, :production_admin)
    end

    def new
      @workorder = Workorder.new
    end

    def create
      Workorder.create(workorder_params)
      @new_workorder = Workorder.new
    end

    def schedule_workorder
      @new_workorder = Workorder.new
      @allocated_product = AllocatedProduct.new
      @default_bom = @workorder.product.default_bom
    end

    def auto_generate_subworkorders
      AdvancedPlanning::WorkorderScheduler.generate_subworkorders(@workorder)
      redirect_to_back(fallback_location: schedule_workorder_manufacturing_workorder_path(@workorder), notice: 'autogenrated_successfully')
    end

    def update
      respond_to do |format|
        format.html do
          if workorder_params[:machine_id].empty?
            redirect_to production_board_path(status: params[:status], area_id: params[:area_id]), alert: t('.select_machine_to_start_production')
          else
            @workorder.update(workorder_params)
            unless params[:origin] == 'operator_view'
              current_data = @workorder&.data
              current_data['current_operation_id'] = params[:workorder][:operation_id]
              @workorder.update_column(:data, current_data)
            end
            if params[:origin] == 'operator_view'
              redirect_to operator_view_path(workorder_params[:machine_id])
            else
              redirect_to production_board_path(status: params[:status], area_id: params[:area_id])
            end
          end
        end
        format.js { @workorder.update(workorder_params) }
        format.json do
          @workorder.update(workorder_params)
          head :ok
        end
      end
    end

    def new_internal
      @order = CustomPropertyDecorator.new(Order.new(internal: true))
      @workorders = @order.workorders.new(internal: true)
      @products = Product.where('is_final_product = ? OR is_semi_finished = ?', true, true)
      @path = create_internal_order_manufacturing_workorders_path
    end

    def create_internal_order
      @order = CustomPropertyDecorator.new(Order.new)
      @users = User.undeleted_user.order_operators
      @order.assign_attributes(order_params)
      product_ids = order_params[:workorders_attributes]&.values&.map { |workorder| workorder[:product_id] }
      products_without_bom = Product.where(id: product_ids).reject(&:default_bom)

      if products_without_bom.any?
        product_names = products_without_bom.map(&:name).join(', ')
        flash[:alert] = t('manufacturing.workorders.create_internal_order.errors.missing_default_bom', products: product_names)
        @products = Product.where('is_final_product = ? OR is_semi_finished = ?', true, true)
        @path = create_internal_order_manufacturing_workorders_path
        render :new_internal and return
      end
      if @order.save
        @order.update(ordered_by: current_user) unless current_user.has_role?(:administrator)
        redirect_to production_board_path, notice: t('.internal_create_notice') and return if @order.internal

        redirect_to board_orders_path, notice: t('users.sessions.order_notice3') and return
      else
        @products = Product.where('is_final_product = ? OR is_semi_finished = ?', true, true)
        @path = create_internal_order_manufacturing_workorders_path
        render :new_internal and return
      end
    end

    def destroy
      if @workorder.internal && user_has_role_production_admin?
        @workorder.destroy
        redirect_to production_board_path, notice: t('.notice')
      else
        redirect_to production_board_path, alert: t('.alert')
      end
    end

    def add_production
      production = CustomPropertyDecorator.new(Production.new)
      production.assign_attributes(production_params.except(:next_operation_id, :next_machine_id))
      if production.save
        if production_params[:next_operation_id].present? && production_params[:next_machine_id].present?
          @workorder = Workorder.find(production_params[:workorder_id])
          current_data = @workorder&.data
          current_data['current_operation_id'] = production_params[:next_operation_id]
          @workorder.update_columns(machine_id: production_params[:next_machine_id], data: current_data)
        end
        return redirect_to params[:back_url], notice: t('.success') if params[:back_url].present?

        redirect_to production_board_path, notice: t('.success')
      else
        return redirect_to params[:back_url], alert: production.errors.full_messages.join(' | ') if params[:back_url].present?

        redirect_to production_board_path, alert: production.errors.full_messages.join(' | ')
      end
    end

    def new_production_modal
      @production = CustomPropertyDecorator.new(Production.new)
      @production.user = current_user
      @custom_properties = CustomProperty.where(related_model: 'Production')
      @origin_path = params[:origin_path]
      @users = current_user.has_role?(:administrator) ? User.undeleted_user.production_operators : [current_user]

      @workorder = Workorder.includes(:product).find(params[:id])
      @boms = @workorder.product&.boms&.active_bom
      selected_bom =  if @workorder.bom
                        @workorder.bom
                      elsif @boms&.active_bom&.count&. > 1
                        @workorder.product&.default_bom
                      else
                        @boms.active_bom&.first
                      end
      @production.bom = selected_bom if @production.bom.nil?
      @machines = []
      if params[:bom_id]

        bom = Bom.find(params[:bom_id])
        product = bom.product
        @production.product = product
        @production.bom = bom
        @production.user = @user
        @boms = product.boms.active_bom
      end

      @current_operation = @workorder.current_operation
      if params[:operation_id]
        @current_operation = Operation.find(params[:operation_id])
      end

      if @current_operation.nil? && @production.bom&.operations&.where&.not(operation_type: 'quality_control')&.count == 1
        @current_operation = @production.bom&.operations&.where&.not(operation_type: 'quality_control')&.first
      end

      if @current_operation
        @current_operation&.operation_associations&.each { |operation_association| @production.sub_productions << SubProduction.new(product_id: operation_association.product_id, quantity: 0, operation_id: operation_association.operation_id, unit: operation_association.unit) }
        @sub_production_products = @current_operation.operation_associations.includes(:product).map(&:product)
        @sub_production_units = @current_operation.operation_associations.map(&:unit)
        @operation_custom_properties = @current_operation.custom_properties
      end

      if params[:next_operation_id].present?
        @operation = Operation.find(params[:next_operation_id])
        @machines = @operation.machines.undeleted_machine.presence || Machine.undeleted_machine
      else
        @machines = @current_operation&.next_operation&.machines&.undeleted_machine.presence || Machine.undeleted_machine
      end
      bom ||= selected_bom
      return unless bom

      associations = bom.associations
      if @current_operation && bom.associations.any? { |association| association.operation_id.present? }
        associations = associations.where(operation_id: @current_operation)
      end
      associations.where('wastable = true OR scrapable = true OR reusable = true').each { |association| @production.wastes << Waste.new(product: association.component, quantity: 0, unit: association.unit, wastable: association.wastable, scrapable: association.scrapable, reusable: association.reusable) }
      associations.where(variable_consumption: true).each { |association| @production.consumed_articles << ConsumedArticle.new(product: association.component, quantity: nil, scrap_rate: 0, unit: association.unit, cost: 0) }
    end

    def set_workorder_to_waiting
      return redirect_to production_board_path(status: params[:status], area_id: params[:area_id]) unless @workorder.machine

      if @workorder.production?
        @workorder.stopping!
      else
        @workorder.to_pending!
      end

      redirect_to production_board_path(status: params[:status], area_id: params[:area_id])
    end

    def duplicate
      order = @workorder.order
      order.transaction do
        new_workorder = order.workorders.create(@workorder.attributes.slice!('id', 'machine_id', 'quantity', 'uuid').merge(quantity: workorder_params[:quantity], status: :pending))
        rest = @workorder.quantity - new_workorder.quantity
        @workorder.update(quantity: rest)
      end
      redirect_to production_board_path
    end

    def show
      operations = @workorder.product.default_bom.operations&.production_operations
      max_step = operations&.maximum(:step)
      @operations = operations.reverse
      productions = @workorder.productions.includes(:operation)
      grouped_productions = productions.group_by(&:operation_id)

      @operation_stats = {}
      cummulative_defective = 0
      @operations.each_with_index do |operation, index|
        current_operation_productions = grouped_productions[operation.id] || []
        total = current_operation_productions.sum { |p| p.quantity.to_f }
        defective = current_operation_productions.sum(&:defective_quantity)
        cummulative_defective += defective
        if operation.step == max_step
          previous_total = @workorder.quantity.to_f
        else
          previous_op = @operations[index - 1]
          previous_total = grouped_productions[previous_op&.id]&.sum(&:quantity).to_f || 0.0
        end

        percentage = previous_total.zero? ? 0.0 : (defective / previous_total) * 100
        total_porcentage = @workorder.quantity.zero? ? 0.0 : (cummulative_defective / @workorder.quantity) * 100
        @operation_stats[operation.id] = {
          total: total,
          defective: defective,
          previous_total: previous_total,
          percentage: percentage.round(2),
          total_porcentage: total_porcentage.round(2)
        }
      end

      @new_workorder = Workorder.new
      @associations = if @workorder.bom
                        @workorder.bom.associations
                      elsif @workorder.product.default_bom
                        @workorder.product.default_bom.associations
                      else
                        []
                      end

      @productions = @workorder.productions.includes(:sub_productions, :consumed_articles, :wastes, :product, :user, machine: { operator_allocations_machines: { operator_allocation: :operator } })
      @sub_productions = @productions.flat_map(&:sub_productions)

      shift_offset = @current_company.working_day_hours_shifting.hours
      downtimes = Downtime.joins(:machine, :workorders)
                          .where(workorders: { id: @workorder.id })
                          .where(user_id: @productions.map(&:user_id), machine_id: @productions.map(&:machine_id), shift_id: @productions.map(&:shift_id))
                          .where(end_datetime: @productions.flat_map { |p| (p.date.beginning_of_day + shift_offset)..(p.date.end_of_day + shift_offset) })
                          .select('downtimes.*, machines.share_per_hour AS machine_share_per_hour')
                          .includes(:machine)

      @downtimes_by_production = downtimes.group_by do |dt|
        @productions.find do |p|
          p.user_id == dt.user_id &&
            p.machine_id == dt.machine_id &&
            p.shift_id.to_s == dt.shift_id.to_s &&
            dt.end_datetime >= (p.date.beginning_of_day + shift_offset) &&
            dt.end_datetime <= (p.date.end_of_day + shift_offset)
        end&.id
      end

      @downtime_costs_by_production = @downtimes_by_production.transform_values do |dts|
        dts.sum { |dt| dt.duration * dt.machine_share_per_hour.to_f }
      end

      @product_custom_properties = CustomProperty.where(related_model: 'Product').ordered_by_position
      @filled_custom_properties = if @workorder.product.present?
                                    @product_custom_properties.select { |cp| @workorder.product.custom_properties[cp.internal_name].present? }
                                  else
                                    []
                                  end

      respond_to do |format|
        format.turbo_stream
      end
    end

    def edit_open_production
      @production = Production.find(params[:production_id])
      @production.user = current_user
      @workorders = @production.machine.workorders
      @users = current_user.has_role?(:administrator) ? User.undeleted_user.production_operators : [current_user]
    end

    def update_open_production
      @production = Production.find(params[:production_id])
      @production.update(production_params)
      @production.product_id = @production.workorder.product.id
      @production.complete!
      @production.save
      redirect_to production_board_path, notice: t('.success')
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
      @redirect_path = params[:redirect_to_board] == 'true' ? production_board_path : operator_view_path(@downtime.machine_id)
      redirect_to @redirect_path, notice: t('.success')
    end

    def edit_open_downtime_issue
      @downtime = Downtime.find(params[:downtime_id])
      @downtime_issue = DowntimeCategory.find(params[:downtime_category_id])
      @downtime_issues = if DowntimeCategory.any?
                           if params[:downtime_category_id].present?
                             DowntimeIssue.where(downtime_category_id: params[:downtime_category_id]).order(sort: :asc)
                           elsif @downtime.downtime_category&.present?
                             @downtime.downtime_category.downtime_issues.order(sort: :asc)
                           else
                             DowntimeIssue.where(downtime_category_id: nil).order(sort: :asc)
                           end
                         else
                           DowntimeIssue.all.order(sort: :asc)
                         end
      @downtime.user = current_user
      @users = current_user.has_role?(:administrator) ? User.undeleted_user.production_operators : [current_user]
    end

    def update_open_downtime_issue
      @downtime = Downtime.find(params[:downtime_id])
      @downtime.update(open_downtime_params)
      @downtime.complete!
      @downtime.save
      redirect_to production_board_path, notice: t('.success')
    end

    def edit_production
      @machine = @production.machine
      @workorder = @production.workorder
      @custom_properties = CustomProperty.where(related_model: 'Production')
      @users = current_user.has_role?(:administrator) ? User.undeleted_user.production_operators : [current_user]
      updated_wastes = @production.wastes.map do |waste|
        assoc = @production.product.default_bom.associations.find_by(component_id: waste.product_id)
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
        redirect_to production_board_path, notice: t('.success')
      else
        redirect_to production_board_path, alert: @production.errors.full_messages
      end
    end

    def close_workorder
      return unless @workorder.close_workorder

      redirect_to production_board_path
    end

    private

    def set_workorder
      @workorder = Workorder.includes(product: :final_product_associations).find(params[:id])
    end

    def workorder_params
      params.require(:workorder).permit(:machine_id, :user_id, :quantity, :product_id, :internal, :order_id, :defective_quantity, :parent_uuid, :next_operation_id, :next_machine_id)
    end

    def production_params
      pasm = params.require(:production).permit(
        :machine_id,
        :user_id,
        :order_id,
        :operation_id,
        :product_id,
        :workorder_id,
        :quantity,
        :weight,
        :defective_quantity,
        :number,
        *custom_properties,
        :date,
        :bom_id,
        :total_weight,
        :unit_weight,
        :defective_weight,
        :global_waste,
        :next_operation_id,
        :next_machine_id,
        wastes_attributes: %i[id product_id quantity unit scrap_quantity waste_type wastable scrapable reusable],
        consumed_articles_attributes: [:id, :product_id, :quantity, :unit, *consumed_article_custom_properties],
        sub_productions_attributes: %i[id product_id quantity unit operation_id production_id]
      ).merge!(
        labor_time: Production.parse_duration_to_float(params[:labor_time_hours].to_f, params[:labor_time_minutes].to_f)
      )

      pasm[:duration] = Production.parse_duration_to_float(params[:duration_hours].to_f, params[:duration_minutes].to_f) if params[:duration_hours] || params[:duration_minutes]
      pasm
    end

    def find_production
      @production = Production.find(params[:production_id])
      @production = CustomPropertyDecorator.new(@production)
    end

    def custom_properties
      CustomProperty.where(related_model: 'Production').pluck(:internal_name)
    end

    def consumed_article_custom_properties
      CustomProperty.where(related_model: 'ConsumedArticle').pluck(:internal_name)
    end

    def open_downtime_params
      params.require(:downtime).permit(
        :downtime_issue_id,
        :user_id,
        :note,
        :planned
      )
    end

    def order_params
      params.require(:order).permit(:customer_id, :duedate, :note, :internal, *custom_properties, :user_geolocation, :delivery_geolocation, :ordered_by_id, :ordered_by_type, demand_line_items_attributes: %i[id product_id quantity _destroy unit_sell_price], workorders_attributes: %i[id product_id internal quantity _destroy])
    end

    def check_edit_workorder_quantity_access(object, _field)
      user_has_role_production_admin? && object.internal
    end
  end
end
