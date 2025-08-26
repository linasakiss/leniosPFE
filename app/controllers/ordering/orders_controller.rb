module Ordering
  class OrdersController < OrderingController
    extend AsyncView::Action
    include ApplicationHelper

    before_action :set_order, except: %i[index deleted_orders deleted_order new create board new_internal pending_orders production_orders delivered_orders refresh_pending_orders_total]
    before_action :decorate_order, only: %i[show edit update]
    before_action :set_paper_trail_whodunnit

    def user_for_paper_trail
      current_user.email
    end

    def pending_orders
      @pending_orders = orders.includes(:customer, :productions, :portal_order, :ordered_by).order(sort: :asc, duedate: :asc).where(step: 'pending')
      @orders = orders.includes(:customer).filtred_params(params).order(id: :desc).paginate(page: params[:page], per_page: 100)
      @order_totals = calculate_orders_totals(@orders)
      @pending_orders_total = sum_order_totals(calculate_orders_totals(@pending_orders))
    end

    def production_orders
      @production_orders = orders.includes(:customer, :productions, :portal_order, :ordered_by).order(sort: :asc).where(step: 'production')
      @orders = orders.includes(:customer).filtred_params(params).order(id: :desc).paginate(page: params[:page], per_page: 100)
      @order_totals = calculate_orders_totals(@orders)
    end

    def delivered_orders
      @delivered_orders = orders.includes(:customer, :productions, :portal_order, :ordered_by).order(sort: :asc).where(step: 'delivered')
      @orders = orders.includes(:customer).filtred_params(params).order(id: :desc).paginate(page: params[:page], per_page: 100)
      @order_totals = calculate_orders_totals(@orders)
    end

    def index
      @customers = Customer.all
      @orders = orders.includes(:customer).filtred_params(params).order(id: :desc).paginate(page: params[:page], per_page: 100)
      @customer = Customer.find(params['customer']) if params['customer'].present?

      @order_totals = calculate_orders_totals(@orders)
    end

    def board
      @orders = orders.includes(:customer).filtred_params(params).order(id: :desc).paginate(page: params[:page], per_page: 100)
      @stock_orders = orders.includes(:customer, :productions, :portal_order, :ordered_by).order(sort: :asc).where(step: 'stocked')
      @order_totals = calculate_orders_totals(@orders)
      @pending_orders = orders.includes(:customer, :productions, :portal_order, :ordered_by).order(sort: :asc, duedate: :asc).where(step: 'pending')
      @pending_orders_total = sum_order_totals(calculate_orders_totals(@pending_orders))
    end

    def show
      @order.copy_clean_workorders_in_demand_line_items!
      @productions = @order.productions.includes(:product, :user, :machine, order: :customer)
      @downtimes = Downtime.normal_downtime.includes(:workorders).where(workorders: { id: @order.workorder_ids })
      @productions = Production.where(workorder_id: @order.workorders.external.map(&:id)) unless @productions.any?
      @transactions = @order.transactions.ordred.includes(:product, :user, :quality_checks, :batch, :delivery_note, :warehouse, order: [:customer]).where(transaction_type: 1, products: { is_final_product: true })
      @receptions = @order.transactions.ordred.includes(:product, :user, :quality_checks, :batch, :delivery_note, :warehouse, order: [:customer]).where(transaction_type: 0, products: { is_component: true })
      @transactions.each { |t| t.quality_checks = t.quality_checks.select(&:assigned?) }
      @receptions.each { |t| t.quality_checks = t.quality_checks.select(&:assigned?) }
      @transaction_custom_props = CustomProperty.where(related_model: 'Transaction').to_a
      @line_item_stocked = @order.line_item_stocked
      @total_stocked = @order.total_stocked
      @materials, @total_materials = prepare_materials_data(@order)

      @line_item_times = calculate_line_items_estimated_and_remaining_times(@order)
    end

    def calculate_line_items_estimated_and_remaining_times(order)
      results = {}

      order.demand_line_items.includes(:product, :workorders).each do |line_item|
        product = line_item.product
        quantity = line_item.quantity.to_f
        order_workorders = Workorder.where(order_id: order.id)
        totals = compute_product_estimates(product, quantity, order_workorders, Set.new)

        results[line_item.id] = {
          estimated_min: totals[:estimated_min],
          estimated_max: totals[:estimated_max],
          remaining_min: totals[:remaining_min],
          remaining_max: totals[:remaining_max]
        }
      end

      results
    end

    def compute_product_estimates(product, quantity, scoped_workorders, visited_products)
      return { estimated_min: 0, estimated_max: 0, remaining_min: 0, remaining_max: 0 } if visited_products.include?(product.id)

      visited_products << product.id

      total_estimated_min = 0.0
      total_estimated_max = 0.0
      total_remaining_min = 0.0
      total_remaining_max = 0.0

      workorders = scoped_workorders.select { |wo| wo.product_id == product.id }

      product.operations.each do |operation|
        oms = operation.operations_machines.select { |om| om.batch_size.to_f.positive? }
        next if oms.empty?

        time_per_unit_values = oms.map { |om| om.batch_duration.to_f / om.batch_size }
        min_time_per_unit = time_per_unit_values.min
        max_time_per_unit = time_per_unit_values.max

        estimated_min = quantity * min_time_per_unit
        estimated_max = quantity * max_time_per_unit

        produced_time_min = 0.0
        produced_time_max = 0.0

        workorders.each do |wo|
          wo.productions.where(operation_id: operation.id).pluck(:quantity).each do |qty|
            produced_time_min += qty.to_f * min_time_per_unit
            produced_time_max += qty.to_f * max_time_per_unit
          end
        end

        remaining_min = [estimated_min - produced_time_min, 0].max
        remaining_max = [estimated_max - produced_time_max, 0].max

        total_estimated_min += estimated_min
        total_estimated_max += estimated_max
        total_remaining_min += remaining_min
        total_remaining_max += remaining_max
      end

      if product.default_bom&.associations
        product.default_bom.associations.each do |assoc|
          component = Product.find_by(id: assoc.component_id)
          next unless component

          component_quantity = assoc.proportion.to_f * quantity

          component_totals = compute_product_estimates(component, component_quantity, scoped_workorders, visited_products)

          total_estimated_min += component_totals[:estimated_min]
          total_estimated_max += component_totals[:estimated_max]
          total_remaining_min += component_totals[:remaining_min]
          total_remaining_max += component_totals[:remaining_max]
        end
      end

      {
        estimated_min: total_estimated_min,
        estimated_max: total_estimated_max,
        remaining_min: total_remaining_min,
        remaining_max: total_remaining_max
      }
    end

    def calculate_orders_totals(orders)
      return {} if orders.blank?

      orders.each_with_object({}) do |order, result|
        totals = { estimated_min: 0.0, estimated_max: 0.0, remaining_min: 0.0, remaining_max: 0.0 }

        calculate_line_items_estimated_and_remaining_times(order).values.each do |t|
          totals[:estimated_min] += t[:estimated_min]
          totals[:estimated_max] += t[:estimated_max]
          totals[:remaining_min] += t[:remaining_min]
          totals[:remaining_max] += t[:remaining_max]
        end

        result[order.id] = totals
      end
    end

    def sum_order_totals(totals_hash)
      totals_hash.values.each_with_object({ estimated_min: 0.0, estimated_max: 0.0, remaining_min: 0.0, remaining_max: 0.0 }) do |t, acc|
        acc[:estimated_min] += t[:estimated_min]
        acc[:estimated_max] += t[:estimated_max]
        acc[:remaining_min] += t[:remaining_min]
        acc[:remaining_max] += t[:remaining_max]
      end
    end

    def refresh_pending_orders_total
      @pending_orders = orders.includes(:customer, :productions, :portal_order, :ordered_by)
                              .where(step: 'pending')
      pending_orders_total = sum_order_totals(calculate_orders_totals(@pending_orders))

      pending_orders_total = if (pending_orders_total[:remaining_min]).zero? && (pending_orders_total[:remaining_max]).zero?
                               'N/A'
                             elsif pending_orders_total[:remaining_min] == pending_orders_total[:remaining_max]
                               format_hours_and_minutes(pending_orders_total[:remaining_min])
                             else
                               "#{format_hours_and_minutes(pending_orders_total[:remaining_min])} (min), #{format_hours_and_minutes(pending_orders_total[:remaining_max])} (max)"
                             end
      render json: { pending_orders_total: pending_orders_total }, status: :ok
    end

    def prepare_materials_data(order)
      materials = Hash.new { |hash, key| hash[key] = { components: [], row_count: 0 } }
      total_materials = Hash.new(0)

      order.demand_line_items.each do |line_item|
        line_item.product.default_bom.associations.each do |association|
          queue = [{
            component: association.component,
            quantity: line_item.quantity * association.proportion,
            semi_finished: association.component.semi_finished?,
            parent: nil
          }]

          until queue.empty?
            current = queue.shift

            material_entry = {
              name: current[:component].name,
              quantity: current[:quantity],
              semi_finished: current[:semi_finished],
              children: []
            }

            if current[:parent].nil?
              materials[line_item.product.name][:components] << material_entry
            else
              parent_entry = find_parent(materials[line_item.product.name][:components], current[:parent])
              parent_entry[:children] << material_entry if parent_entry
            end

            total_materials[current[:component].name] += current[:quantity]

            next unless current[:semi_finished]

            current[:component].default_bom.associations.each do |sub_association|
              queue.push({
                           component: sub_association.component,
                           quantity: current[:quantity] * sub_association.proportion,
                           semi_finished: sub_association.component.semi_finished?,
                           parent: current[:component].name
                         })
            end
          end
        end

        materials[line_item.product.name][:row_count] = calculate_total_rows(materials[line_item.product.name][:components])
      end

      [materials, total_materials]
    end

    def new
      @order = CustomPropertyDecorator.new(Order.new)
      @workorders = @order.workorders.new
      @products = Product.includes(:prices).where('is_final_product = ? OR is_semi_finished = ?', true, true)
      @users = User.undeleted_user.order_operators
      @customers = Customer.all
      @custom_properties = CustomProperty.where(related_model: 'Order')
    end

    def new_internal
      @order = CustomPropertyDecorator.new(Order.new(internal: true))
      @workorders = @order.workorders.new(internal: true)
      @products = Product.includes(:prices).where('is_final_product = ? OR is_semi_finished = ?', true, true)
      @path = new_internal_orders_path
    end

    def create
      @order = CustomPropertyDecorator.new(Order.new)
      @users = User.undeleted_user.order_operators

      @order.assign_attributes(order_params)

      product_ids = order_params[:demand_line_items_attributes]&.values&.map { |demand_line_items_attribute| demand_line_items_attribute[:product_id] }
      products_without_bom = Product.where(id: product_ids).reject(&:default_bom)

      if products_without_bom.any?
        product_names = products_without_bom.map(&:name).join(', ')
        @products = Product.includes(:prices).where('is_final_product = ? OR is_semi_finished = ?', true, true) # Ensure products are loaded
        flash[:alert] = t('manufacturing.workorders.create_internal_order.errors.missing_default_bom', products: product_names)
        render :new and return
      end

      if @order.save
        @order.update(ordered_by: current_user) unless current_user.has_role?(:administrator)
        redirect_to production_board_path, notice: t('.internal_create_notice') and return if @order.internal

        redirect_to board_orders_path, notice: t('users.sessions.order_notice3') and return
      else
        @products ||= Product.includes(:prices).where('is_final_product = ? OR is_semi_finished = ?', true, true) # Ensure products are loaded
        @customers = Customer.all
        flash[:alert] = t('users.sessions.order_alert')
        render :new and return
      end
    end

    def edit
      @order.copy_clean_workorders_in_demand_line_items!
      @products = Product.includes(:prices).where('is_final_product = ? OR is_semi_finished = ?', true, true)
      @workorders = @order.clean_workorders
      @users = User.undeleted_user.order_operators
      @customers = Customer.all
      @custom_properties = CustomProperty.where(related_model: 'Order')
    end

    def update
      if @order.update(order_params)
        redirect_to orders_path, notice: t('users.sessions.order_notice4')
      else
        @users = User.undeleted_user.order_operators
        @customers = Customer.all
        @products = Product.includes(:prices).where('is_final_product = ? OR is_semi_finished = ?', true, true)
        render :edit, alert: t('users.sessions.order_alert')
      end
    end

    def history
      @versions = @order.versions.includes(:item).reverse
    end

    def deleted_orders
      @deleted_orders = PaperTrail::Version.where(item_type: 'Order', event: 'destroy')
      @portal_orders = @deleted_orders.map(&:reify)
    end

    def deleted_order
      version = PaperTrail::Version.find(params[:version_id])
      @portal_order = version.reify
      @versions = @portal_order.versions.includes(:item)
    end

    def destroy
      if @order.destroy
        redirect_to board_orders_path, notice: t('users.sessions.order_notice5')
      else
        redirect_to board_orders_path, alert: "Erreur: #{@order.erros}"
      end
    end

    def set_to_production
      @order.production!
      handle_drag_and_drop
    end

    def set_to_pending
      @order.pending!
      handle_drag_and_drop
    end

    def set_to_stocked
      @order.stocked!
      handle_drag_and_drop
    end

    def set_to_delivered
      @order.delivered!
      handle_drag_and_drop
    end

    def set_to_archived
      @order.archived!
      handle_drag_and_drop
    end

    private

    def calculate_total_rows(components)
      components.sum do |component|
        1 + calculate_total_rows(component[:children]) # 1 for the current material, plus the total for its children
      end
    end

    def find_parent(components, parent_name)
      components.each do |component|
        return component if component[:name] == parent_name

        found = find_parent(component[:children], parent_name)
        return found if found
      end
      nil
    end

    def order_params
      params.require(:order).permit(:customer_id, :duedate, :note, :internal, *custom_properties, :user_geolocation, :delivery_geolocation, :ordered_by_id, :ordered_by_type, demand_line_items_attributes: %i[id product_id quantity _destroy unit_sell_price], workorders_attributes: %i[id product_id internal quantity _destroy])
    end

    def decorate_order
      @order = CustomPropertyDecorator.new(@order)
    end

    def orders
      @current_company.display_internal_orders == true ? Order : Order.external
    end

    def custom_properties
      CustomProperty.where(related_model: 'Order').pluck(:internal_name)
    end

    def handle_drag_and_drop
      return head :ok if params['drag_and_drop']
    end

    def set_order
      @order = Order.includes(:demand_line_items).find(params[:id])
    end
  end
end
