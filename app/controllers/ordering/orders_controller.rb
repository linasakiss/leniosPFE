module Ordering
  class OrdersController < OrderingController
    extend AsyncView::Action
    include ApplicationHelper

    before_action :set_order, except: %i[index deleted_orders deleted_order new create board new_internal pending_orders production_orders delivered_orders refresh_pending_orders_total refresh_production_orders_total]
    before_action :decorate_order, only: %i[show edit update]
    before_action :set_paper_trail_whodunnit

    def user_for_paper_trail
      current_user.email
    end

    def pending_orders
      @pending_orders = orders.includes(:customer, :productions, :portal_order, :ordered_by).order(sort: :asc, duedate: :asc).where(step: 'pending')
      @orders = orders.includes(:customer).filtred_params(params).order(id: :desc).paginate(page: params[:page], per_page: 100)
      @order_totals = extract_orders_totals(@orders)
      @pending_orders_total = sum_cached_totals(@pending_orders)
    end

    def production_orders
      @production_orders = orders.includes(:customer, :productions, :portal_order, :ordered_by).order(sort: :asc).where(step: 'production')
      @orders = orders.includes(:customer).filtred_params(params).order(id: :desc).paginate(page: params[:page], per_page: 100)
      @order_totals = extract_orders_totals(@orders)
      @production_orders_total = sum_cached_totals(@production_orders)
    end

    def delivered_orders
      @delivered_orders = orders.includes(:customer, :productions, :portal_order, :ordered_by).order(sort: :asc).where(step: 'delivered')
      @orders = orders.includes(:customer).filtred_params(params).order(id: :desc).paginate(page: params[:page], per_page: 100)
      @order_totals = extract_orders_totals(@orders)
    end

    def index
      @customers = Customer.all
      since, till = parse_date_filters(params)

      @since_val = since&.strftime('%Y-%m-%d')
      @till_val  = till&.strftime('%Y-%m-%d')
      @orders = orders.includes(:customer, :workorders, demand_line_items: :product).order(id: :desc).filtred_params(params.merge(since: since, till: till)).paginate(page: params[:page], per_page: 100)
      @order_totals = extract_orders_totals(@orders)
      @products_for_orders = Product.joins(demand_line_items: :order).merge(@orders.except(:limit, :offset, :order)).distinct.order(:name)
      @pending_workorder_ids =
        @orders.flat_map do |order|
          order.workorders.select(&:pending?).map(&:id)
        end
    end

    def parse_date_filters(params)
      since =
        if params[:since].present?
          DateTime.parse(params[:since]).beginning_of_day rescue nil
        end

      till =
        if params[:current].present?
          Time.zone.today.end_of_day
        elsif params[:till].present?
          DateTime.parse(params[:till]).end_of_day rescue nil
        end

      [since, till]
    end

    def board
      @orders = orders.includes(:customer, :workorders).filtred_params(params).order(id: :desc).paginate(page: params[:page], per_page: 100)
      @stock_orders = orders.includes(:customer, :productions, :portal_order, :ordered_by).where(step: 'stocked').order(sort: :asc)
      @order_totals = extract_orders_totals(@orders)
      @pending_orders = orders.includes(:customer, :productions, :portal_order, :ordered_by).where(step: 'pending').order(sort: :asc, duedate: :asc)
      @pending_orders_total = sum_cached_totals(@pending_orders)
      @production_orders = orders.includes(:customer, :productions, :portal_order, :ordered_by).where(step: 'production').order(sort: :asc)
      @production_orders_total = sum_cached_totals(@production_orders)
      @pending_workorder_ids =
        @orders.flat_map do |order|
          order.workorders.select(&:pending?).map(&:id)
        end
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
      @line_item_times = @order.totals_cache&.except('order_totals')&.transform_values { |v| v.transform_keys(&:to_sym) }
      @delivered_quantities = Transaction.where(transactionable_type: 'DeliveryNote', transactionable_id: @order.delivery_notes.ids).group(:product_id).sum(:quantity)
    end

    def sum_cached_totals(orders)
      orders.each_with_object({ estimated_min: 0, estimated_max: 0, remaining_min: 0, remaining_max: 0 }) do |order, acc|
        next if order.totals_cache.blank? || order.totals_cache['order_totals'].blank?

        totals = order.totals_cache['order_totals']
        acc[:estimated_min] += totals['estimated_min'].to_f
        acc[:estimated_max] += totals['estimated_max'].to_f
        acc[:remaining_min] += totals['remaining_min'].to_f
        acc[:remaining_max] += totals['remaining_max'].to_f
      end
    end

    def extract_orders_totals(orders)
      return {} if orders.blank?

      orders.each_with_object({}) do |order, result|
        cache = order.totals_cache || {}
        order_totals = cache['order_totals'] || {}
        result[order.id] = {
          estimated_min: order_totals['estimated_min'].to_f,
          estimated_max: order_totals['estimated_max'].to_f,
          remaining_min: order_totals['remaining_min'].to_f,
          remaining_max: order_totals['remaining_max'].to_f
        }
      end
    end

    def refresh_pending_orders_total
      @pending_orders = orders.includes(:customer, :productions, :portal_order, :ordered_by).where(step: 'pending')
      totals = sum_cached_totals(@pending_orders)
      pending_orders_total = if totals[:remaining_min].zero? && totals[:remaining_max].zero?
                               'N/A'
                             elsif totals[:remaining_min] == totals[:remaining_max]
                               format_hours_and_minutes(totals[:remaining_min])
                             else
                               "#{format_hours_and_minutes(totals[:remaining_min])} (min), #{format_hours_and_minutes(totals[:remaining_max])} (max)"
                             end

      render json: { pending_orders_total: pending_orders_total }, status: :ok
    end

    def refresh_production_orders_total
      @production_orders = orders.includes(:customer, :productions, :portal_order, :ordered_by).where(step: 'production')
      production_orders_total = sum_cached_totals(@production_orders)
      production_orders_total = if (production_orders_total[:remaining_min]).zero? && (production_orders_total[:remaining_max]).zero?
                                  'N/A'
                                elsif production_orders_total[:remaining_min] == production_orders_total[:remaining_max]
                                  format_hours_and_minutes(production_orders_total[:remaining_min])
                                else
                                  "#{format_hours_and_minutes(production_orders_total[:remaining_min])} (min), #{format_hours_and_minutes(production_orders_total[:remaining_max])} (max)"
                                end
      render json: { production_orders_total: production_orders_total }, status: :ok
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
        @custom_properties = CustomProperty.where(related_model: 'Order')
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
