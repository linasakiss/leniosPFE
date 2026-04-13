module Bi
  class ReportsController < BiController
    before_action :find_formula, only: %i[daily_energy ratio_daily_consumed_electricity]

    def daily_orders_value
      # Base query with date range
      base_query = DemandLineItem.includes(:order)
        .where(orders: { 
          duedate: (params[:since] + @current_company.working_day_hours_shifting.hours)..(params[:till] + @current_company.working_day_hours_shifting.hours)
        })
      
      # Apply product filter
      if params[:product_ids].present?
        base_query = base_query.where(product_id: params[:product_ids])
      end
      
      # Apply customer filter
      if params[:customer_ids].present?
        base_query = base_query.joins(order: :customer).where(orders: { customer_id: params[:customer_ids] })
      end
      
      demand_line_item_by_day = base_query.group_by { |item| item.order.duedate.to_date }
      @data = demand_line_item_by_day.map { |date, items| [date, items.sum(&:total_sell_price)] }
      
      @daily_orders_table = demand_line_item_by_day.map do |date, items|
        {
          date: date.strftime('%Y-%m-%d'),
          total_value: items.sum(&:total_sell_price),
          order_count: items.map(&:order_id).uniq.count,
          item_count: items.count
        }
      end.sort_by { |item| item[:date] }.reverse

      render partial: 'daily_orders_value'
    end

    def calculate_consumed_electricity(argument)
      Machine.new.calculate_consumed_electricity(params[:since], params[:till], argument)
    end

    def energy
      @sorted_energy_consumptions_datapoints = calculate_consumed_electricity(machine_id: 0)
      render partial: 'energy'
    end

    def cumulative_goal_rate
      goals = Goal.where(goal_timeframe: :monthly, year: Time.zone.now.year, goal_type: params[:goal_type])
      @cumulative_goals_target = goals.sum(:target)
      @cumulative_goals_achievement = goals.sum(:current_achievement)
      @last_year_achievement = 0
      @cumulative_goals_achievement_percentage = @cumulative_goals_achievement.percent_of(@cumulative_goals_target).round(2)
      goals.each do |goal|
        @last_year_achievement += goal.last_year_value
      end
      @last_year_cumulative_goals_achievement_percentage = (@cumulative_goals_achievement - @last_year_achievement).percent_of(@last_year_achievement).round(2)
      render partial: 'cumulative_goal_rate'
    end

    def ordered_produced_delivered
      @chart = [
        {
          name: t('.ordered'),
          data: DemandLineItem.includes(:product).where(products: { is_final_product: true }).filtred_params(params).group('products.name').sum(:quantity),
          stack: 'stack 1'
        },
        {
          name: t('.planned'),
          data: Workorder.includes(:product).where(products: { is_final_product: true }).filtred_params(params).group('products.name').sum(:quantity),
          stack: 'stack 2'
        },
        {
          name: t('.produced'),
          data: Production.includes(:product).where(products: { is_final_product: true }).filtred_params(params).group('products.name').sum(:quantity),
          stack: 'stack 3'
        },
        {
          name: t('.delivered'),
          data: Transaction.includes(:product).where(transaction_type: :out, products: { is_final_product: true }).filtred_params(params).group('products.name').sum(:quantity),
          stack: 'stack 4'
        }
      ]
      render partial: 'ordered_produced_delivered'
    end

    def orders_per_user
      # Base query for line items
      base_query = DemandLineItem.joins(:order)
        .where(orders: { 
          duedate: (params[:since] + @current_company.working_day_hours_shifting.hours)..(params[:till] + @current_company.working_day_hours_shifting.hours)
        })
        .joins("LEFT OUTER JOIN users ON users.id = orders.ordered_by_id AND orders.ordered_by_type = 'User'")
        .joins(:product)
        .where(products: { is_final_product: true })
      
      if params[:product_id].present?
  demand_line_items = demand_line_items.where(product_id: params[:product_id])
end

if params[:customer_id].present?
  demand_line_items = demand_line_items.joins(order: :customer).where(orders: { customer_id: params[:customer_id] })
end
      
      @chart_data = base_query
        .group('products.name', 'users.id', "CONCAT(users.firstname, users.lastname)")
        .select('products.name as product_name, CONCAT(users.firstname, users.lastname) as user_name, SUM(demand_line_items.quantity) as total_qty')
        .map { |item| item }
        .group_by { |item| item.product_name }
        .map do |product_name, items|
          {
            name: product_name,
            data: items.each_with_object({}) { |item, hash| hash[item.user_name] = item.total_qty.to_i },
            stack: 'stack 1'
          }
        end
      
      @table_data = prepare_orders_table_data('quantity')
      @chart = @chart_data
      
      render partial: 'orders_per_user'
    end

    def orders_per_user_value
      # Base query for line items
      base_query = DemandLineItem.joins(:order)
        .where(orders: { 
          duedate: (params[:since] + @current_company.working_day_hours_shifting.hours)..(params[:till] + @current_company.working_day_hours_shifting.hours)
        })
        .joins("LEFT OUTER JOIN users ON users.id = orders.ordered_by_id AND orders.ordered_by_type = 'User'")
        .joins(:product)
        .where(products: { is_final_product: true })
      
     if params[:product_id].present?
  demand_line_items = demand_line_items.where(product_id: params[:product_id])
end

if params[:customer_id].present?
  demand_line_items = demand_line_items.joins(order: :customer).where(orders: { customer_id: params[:customer_id] })
end
      
      @chart_data = base_query
        .group('products.name', 'users.id', "CONCAT(users.firstname, users.lastname)")
        .select('products.name as product_name, CONCAT(users.firstname, users.lastname) as user_name, SUM(demand_line_items.total_sell_price) as total_value')
        .map { |item| item }
        .group_by { |item| item.product_name }
        .map do |product_name, items|
          {
            name: product_name,
            data: items.each_with_object({}) { |item, hash| hash[item.user_name] = item.total_value.to_f },
            stack: 'stack 1'
          }
        end
      
      @table_data = prepare_orders_table_data('value')
      @chart = @chart_data
      
      render partial: 'orders_per_user_value'
    end

    def productions_per_user
      @productions_per_user = User.undeleted_user.produced_quantity_per_user(@current_company, params)
      render partial: 'productions_per_user'
    end

    def productions_per_machine
      @productions_per_machine = Machine.undeleted_machine.where.not(id: @current_company.reports_excluded_machine_ids.map(&:to_i)).each_with_object({}) do |machine, hash|
        hash[machine.name] = machine.productions.filtred_params(params).sum(:quantity)
      end
      render partial: 'productions_per_machine'
    end

    def productions_per_family
      @productions_per_family = ProductCategory.where(final_product: true).where.not(id: @current_company.reports_excluded_product_category_ids.map(&:to_i)).each_with_object({}) do |product_category, hash|
        hash[product_category.name] = Production.where(product_id: product_category.products.pluck(:id)).filtred_params(params).sum(:quantity)
      end
      render partial: 'productions_per_family'
    end

    def monthly_goal_rate
      goal_type = params[:goal_type].nil? ? 'production_quantity' : params[:goal_type]
      goals = Goal.where(goal_timeframe: :monthly, month: params[:since].month, year: params[:since].year, goal_type: goal_type)
      @goals_target = goals.sum(:target)
      @goals_achievement = goals.sum(:current_achievement)
      @last_year_achievement = 0
      goals.each do |goal|
        @last_year_achievement += goal.last_year_value
      end
      render partial: 'monthly_goal_rate'
    end

    def daily_production
      daily_production = Production.joins(:product).where('products.is_final_product = ?', 'true').group_by_day(:date).filtred_params(params).sum(:quantity)
      average_production = daily_production.map { |k, _v| [k, (daily_production.values.sum / daily_production.values.count).round] }
      @daily_production = [{ name: t('.daily_production'), data: daily_production }, { name: t('.average_production'), data: average_production }]

      downtimes = Downtime.normal_downtime.group_by_day(:end_datetime).filtred_params(params).sum(:duration)

      @downtimes = DowntimeIssue.joins(:downtimes).where(downtimes: { end_datetime: ((params[:since])..(params[:till])) }).uniq.map do |downtime_issue|
        data = downtimes.map do |k, _v|
          [l(k, format: :short), Downtime.normal_downtime.where(end_datetime: ((k.beginning_of_day)..(k.end_of_day))).where(downtime_issue: downtime_issue).sum(:duration)]
        end
        {
          name: downtime_issue.safe_name,
          data: data
        }
      end
      render partial: 'daily_production'
    end

    def daily_energy
      sorted_energy_consumptions_datapoints = calculate_consumed_electricity(machine_id: 0)
      productions = Production.new.produced_quantity_between(params[:since], params[:till])
      @reference = t('activerecord.attributes.production.piece')
      @sum_quantity = productions.sum(:quantity)
      sorted_energy_consumptions_datapoints&.each do |_name, datapoints|
        @general_counter_consumed_electricity = datapoints&.map { |_key, value| value }&.sum&.round(3)
      end
      @average_consumed_electricity = @general_counter_consumed_electricity / @sum_quantity

      daily_energy_consumption = sorted_energy_consumptions_datapoints.map do |k, v|
        { k => v.group_by { |data| [DateTime.parse(data[0]).strftime('%Y-%m-%d'), data[2]] }.transform_values { |data_per_day| data_per_day.sum { |item| item[1] } }.map { |key, value| [key[0], value, key[1]] } }
      end
      @daily_energy_grouped = daily_energy_consumption.each_with_index.map do |energy_data, index|
        energy_data.keys.map { |date| [date, daily_energy_consumption[index][date]] }
      end
      execute_energy_fromula

      render partial: 'daily_energy'
    end

    def ratio_daily_consumed_electricity
      sorted_energy_consumptions_datapoints = calculate_consumed_electricity(machine_id: 0)
      @sum_quantity = Production.new.produced_quantity_between(params[:since], params[:till]).sum(:quantity)
      @average_daily_consumed_electricity = {}

      sorted_energy_consumptions_datapoints.each do |_k, v|
        daily_data = v.group_by { |data| DateTime.parse(data[0]).strftime('%Y-%m-%d') }
        daily_data.each do |date, consumption_data|
          total_consumed_electricity = consumption_data.sum { |item| item[1] }
          average_consumed_electricity = total_consumed_electricity / @sum_quantity.to_f
          execute_energy_fromula
          @average_daily_consumed_electricity[date] = average_consumed_electricity
        end
      end

      render partial: 'ratio_daily_consumed_electricity'
    end

    def daily_energy_sensor
      @daily_energy_data = Energy.where.not(sensor_type: 'general').map do |energy|
        sorted_energy_consumptions_datapoints = calculate_consumed_electricity(sensor_id: energy.id)
        daily_energy_consumption = sorted_energy_consumptions_datapoints.map do |k, v|
          { k => v.group_by { |data| [DateTime.parse(data[0]).strftime('%Y-%m-%d'), data[2]] }.transform_values { |data_per_day| data_per_day.sum { |item| item[1] } }.map { |key, value| [key[0], value, key[1]] } }
        end

        @daily_energy_grouped = daily_energy_consumption.each_with_index.map do |energy_data, index|
          energy_data.keys.map { |date| [date, daily_energy_consumption[index][date]] }
        end
      end

      render partial: 'daily_energy_sensor'
    end

    def daily_productions_per_machine
      machine_ids = params[:machine_ids]&.reject(&:blank?)

      selected_machines = if machine_ids.present?
                            Machine.undeleted_machine.where(id: machine_ids)
                          else
                            Machine.undeleted_machine
                          end

      @daily_productions = selected_machines.map do |machine|
        {
          name: machine.name,
          data: machine.productions
                       .joins(:product)
                       .where(products: { is_final_product: true })
                       .group_by_day(:date)
                       .filtred_params(params)
                       .sum(:quantity)
        }
      end

      render partial: 'daily_productions_per_machine'
    end

    def topdowntime
      downtimes = Downtime.normal_downtime.joins(:downtime_issue).filtred_params(params).group('downtime_issues.id').sum(:duration)
      sorted_downtimes = downtimes.sort_by { |_k, v| v }[0..9].reverse.to_h

      @chart = Machine.undeleted_machine.map do |machine|
        data = sorted_downtimes.map do |k, _v|
          [DowntimeIssue.find(k).safe_name, Downtime.filtred_params(params).where(machine_id: machine.id, downtime_issue_id: k).sum(:duration)]
        end
        {
          name: machine.name,
          data: data
        }
      end

      render partial: 'topdowntime'
    end

    def total_bar
      @machines = Machine.undeleted_machine
      @machines_products_quantity = {}
      @machines_products_duration = {}
      @machines_products_labor_time = {}
      @machines_productions_quantity = {}
      @machine_downtimes = {}
      @machines.each do |machine|
        @machines_products_quantity[machine.name] = machine.productions.join_product.filtred_params(params).group('products.name').sum(:quantity)
        @machines_productions_quantity[machine.name] = machine.productions.join_product.filtred_params(params).sum(:quantity)
        @machines_products_duration[machine.name] = machine.productions.join_product.filtred_params(params).group('products.name').sum(:duration)
        @machines_products_labor_time[machine.name] = machine.productions.join_product.filtred_params(params).group('products.name').sum(:labor_time)
        @machine_downtimes[machine.name] = machine.downtimes.joins(:downtime_issue).filtred_params(params).group('downtime_issues.id').sum(:duration)
      end
      @machines_productions_quantity_percentage = hash_to_percentage(@machines_productions_quantity)
      @downtime_issues_mapping = DowntimeIssue.all.each_with_object({}) { |downtime_issue, hsh| hsh[downtime_issue.id] = downtime_issue.safe_name }
      @machines_mapping = Machine.undeleted_machine.each_with_object({}) { |machine, hsh| hsh[machine.name] = machine.id }
      query_compared_period
    end
     
    def orders_per_customer
      # Base query
      query = Customer
        .joins(orders: :demand_line_items)
        .where(orders: { 
          duedate: (params[:since] + @current_company.working_day_hours_shifting.hours)..(params[:till] + @current_company.working_day_hours_shifting.hours)
        })
      
     if params[:product_id].present?
  demand_line_items = demand_line_items.where(product_id: params[:product_id])
end

if params[:customer_id].present?
  demand_line_items = demand_line_items.joins(order: :customer).where(orders: { customer_id: params[:customer_id] })
end
      customer_data = query
        .select('customers.id, customers.name, SUM(demand_line_items.total_sell_price) as total_value')
        .group('customers.id, customers.name')
        .map do |customer|
          { customer_name: customer.name, total: customer.total_value.to_f }
        end
        .sort_by { |item| -item[:total] }
      
      @table_data = {
        customers_summary: customer_data,
        grand_total: customer_data.sum { |c| c[:total] }
      }
      
      chart_data = customer_data.map { |c| [c[:customer_name], c[:total]] }
      
      if chart_data.empty?
        @chart = [{ name: 'Order Value', data: {} }]
      else
        @chart = [{ name: 'Order Value', data: chart_data.to_h }]
      end
      
      render partial: 'orders_per_customer'
    end

    def orders_per_product
      # Base query
      query = Product
        .where(is_final_product: true)
        .joins(demand_line_items: { order: :customer })
        .where(orders: { 
          duedate: (params[:since] + @current_company.working_day_hours_shifting.hours)..(params[:till] + @current_company.working_day_hours_shifting.hours)
        })
      
     if params[:product_id].present?
  demand_line_items = demand_line_items.where(product_id: params[:product_id])
end

if params[:customer_id].present?
  demand_line_items = demand_line_items.joins(order: :customer).where(orders: { customer_id: params[:customer_id] })
end
      
      product_data = query
        .select('products.id, products.name, customers.id as customer_id, customers.name as customer_name, SUM(demand_line_items.quantity) as total_quantity')
        .group('products.id, products.name, customers.id, customers.name')
      
      products_summary = {}
      
      product_data.each do |item|
        product_id = item.id
        products_summary[product_id] ||= {
          product_name: item.name,
          total_quantity: 0,
          customers: []
        }
        products_summary[product_id][:total_quantity] += item.total_quantity.to_i
        products_summary[product_id][:customers] << item.customer_name unless products_summary[product_id][:customers].include?(item.customer_name)
      end
      
      product_values = Product
        .where(is_final_product: true)
        .joins(demand_line_items: :order)
        .where(orders: { 
          duedate: (params[:since] + @current_company.working_day_hours_shifting.hours)..(params[:till] + @current_company.working_day_hours_shifting.hours)
        })
        .select('products.id, products.name, SUM(demand_line_items.total_sell_price) as total_value')
        .group('products.id, products.name')
        .index_by { |p| p.id }
      
      @table_data = products_summary.map do |product_id, data|
        product_value = product_values[product_id]
        {
          product_name: data[:product_name],
          quantity: data[:total_quantity],
          value: product_value ? product_value.total_value.to_f : 0,
          customer_count: data[:customers].count,
          customer_names: data[:customers].join(', ')
        }
      end.sort_by { |item| -item[:value] }
      
      chart_data = @table_data.map { |item| [item[:product_name], item[:quantity]] }.sort_by { |item| -item[1] }
      
      @chart = [{ name: 'Quantity', data: chart_data.to_h }]
      
      render partial: 'orders_per_product'
    end

    # ========== TABLE-ONLY ACTIONS ==========

    def orders_per_user_table
      @table_data = prepare_orders_table_data('quantity')
      render partial: 'orders_per_user_table'
    end

    def orders_per_user_value_table
      @table_data = prepare_orders_table_data('value')
      render partial: 'orders_per_user_value_table'
    end

    def orders_per_customer_table
      customer_data = Customer
        .joins(orders: { demand_line_items: :product })
        .where(orders: { 
          duedate: (params[:since] + @current_company.working_day_hours_shifting.hours)..(params[:till] + @current_company.working_day_hours_shifting.hours)
        })
        .where(products: { is_final_product: true })
        .select('customers.id, customers.name, customers.reference, customers.contact_name, 
                 STRING_AGG(DISTINCT products.name, \', \') as product_names,
                 SUM(demand_line_items.total_sell_price) as total_value')
        .group('customers.id, customers.name, customers.reference, customers.contact_name')
        .map do |customer|
          { 
            customer_name: customer.name,
            product_names: customer.product_names,
            reference: customer.reference,
            contact_name: customer.contact_name,
            total: customer.total_value.to_f
          }
        end
        .sort_by { |item| -item[:total] }
      
      @table_data = {
        customers_summary: customer_data,
        grand_total: customer_data.sum { |c| c[:total] }
      }
      
      render partial: 'orders_per_customer_table'
    end

    def orders_per_product_table
      product_data = Product
        .where(is_final_product: true)
        .joins(demand_line_items: { order: :customer })
        .where(orders: { 
          duedate: (params[:since] + @current_company.working_day_hours_shifting.hours)..(params[:till] + @current_company.working_day_hours_shifting.hours)
        })
        .select('products.id, products.name, customers.id as customer_id, customers.name as customer_name, SUM(demand_line_items.quantity) as total_quantity, SUM(demand_line_items.total_sell_price) as total_value')
        .group('products.id, products.name, customers.id, customers.name')
      
      products_summary = {}
      
      product_data.each do |item|
        product_id = item.id
        products_summary[product_id] ||= {
          product_name: item.name,
          total_quantity: 0,
          total_value: 0,
          customers: []
        }
        products_summary[product_id][:total_quantity] += item.total_quantity.to_i
        products_summary[product_id][:total_value] += item.total_value.to_f
        products_summary[product_id][:customers] << item.customer_name unless products_summary[product_id][:customers].include?(item.customer_name)
      end
      
      @table_data = products_summary.map do |product_id, data|
        {
          product_name: data[:product_name],
          quantity: data[:total_quantity],
          value: data[:total_value],
          customer_count: data[:customers].count,
          customer_names: data[:customers].join(', ')
        }
      end.sort_by { |item| -item[:value] }
      
      render partial: 'orders_per_product_table'
    end

    def daily_orders_value_table
      demand_line_item_by_day = DemandLineItem.includes(:order).where({ 
        orders: { duedate: (params[:since] + @current_company.working_day_hours_shifting.hours)..(params[:till] + @current_company.working_day_hours_shifting.hours) } 
      }).group_by { |demand_line_item| demand_line_item.order.duedate.to_date }
      
      @daily_orders_table = demand_line_item_by_day.map do |date, demand_line_items|
        {
          date: date.strftime('%Y-%m-%d'),
          total_value: demand_line_items.sum(&:total_sell_price),
          order_count: demand_line_items.map(&:order_id).uniq.count,
          item_count: demand_line_items.count
        }
      end.sort_by { |item| item[:date] }.reverse
      
      render partial: 'daily_orders_value_table'
    end

    # Most Ordered Products (by quantity) - CHART
    def most_ordered_products
      product_data = Product
        .where(is_final_product: true)
        .joins(demand_line_items: :order)
        .where(orders: { 
          duedate: (params[:since] + @current_company.working_day_hours_shifting.hours)..(params[:till] + @current_company.working_day_hours_shifting.hours)
        })
        .select('products.id, products.name, SUM(demand_line_items.quantity) as total_quantity')
        .group('products.id, products.name')
        .having('SUM(demand_line_items.quantity) > 0')
      
      # Apply product filter
      if params[:product_ids].present?
        product_data = product_data.where(products: { id: params[:product_ids] })
      end
      
      # Apply customer filter
      if params[:customer_ids].present?
        product_data = product_data.where(orders: { customer_id: params[:customer_ids] })
      end
      
      # Apply sorting
      if params[:sort_quantity].present?
        order_direction = params[:sort_quantity] == 'desc' ? 'DESC' : 'ASC'
        product_data = product_data.order("total_quantity #{order_direction}")
      else
        product_data = product_data.order('total_quantity DESC')
      end
      
      product_data = product_data.limit(10)
      
      @chart_data = product_data.map { |p| [p.name, p.total_quantity.to_i] }
      @chart = [{ name: 'Quantity', data: @chart_data.to_h }]
      
      @table_data = product_data.map.with_index(1) do |p, index|
        {
          rank: index,
          product_name: p.name,
          quantity: p.total_quantity.to_i
        }
      end
      
      @grand_total = @table_data.sum { |p| p[:quantity] }
      
      render partial: 'most_ordered_products'
    end

    # Most Ordered Products (by quantity) - TABLE
    def most_ordered_products_table
      product_data = Product
        .where(is_final_product: true)
        .joins(demand_line_items: :order)
        .where(orders: { 
          duedate: (params[:since] + @current_company.working_day_hours_shifting.hours)..(params[:till] + @current_company.working_day_hours_shifting.hours)
        })
        .select('products.id, products.name, SUM(demand_line_items.quantity) as total_quantity')
        .group('products.id, products.name')
        .having('SUM(demand_line_items.quantity) > 0')
      
      # Apply product filter
      if params[:product_ids].present?
        product_data = product_data.where(products: { id: params[:product_ids] })
      end
      
      # Apply customer filter
      if params[:customer_ids].present?
        product_data = product_data.where(orders: { customer_id: params[:customer_ids] })
      end
      
      # Apply sorting
      if params[:sort_quantity].present?
        order_direction = params[:sort_quantity] == 'desc' ? 'DESC' : 'ASC'
        product_data = product_data.order("total_quantity #{order_direction}")
      else
        product_data = product_data.order('total_quantity DESC')
      end
      
      product_data = product_data.limit(10)
      
      @table_data = product_data.map.with_index(1) do |p, index|
        {
          rank: index,
          product_name: p.name,
          quantity: p.total_quantity.to_i
        }
      end
      
      @grand_total = @table_data.sum { |p| p[:quantity] }
      
      render partial: 'most_ordered_products_table'
    end

    # Most Profitable Products (by value) - CHART
    def most_profitable_products
      product_data = Product
        .where(is_final_product: true)
        .joins(demand_line_items: :order)
        .where(orders: { 
          duedate: (params[:since] + @current_company.working_day_hours_shifting.hours)..(params[:till] + @current_company.working_day_hours_shifting.hours)
        })
        .select('products.id, products.name, SUM(demand_line_items.total_sell_price) as total_value')
        .group('products.id, products.name')
        .having('SUM(demand_line_items.total_sell_price) > 0')
      
      # Apply product filter
      if params[:product_ids].present?
        product_data = product_data.where(products: { id: params[:product_ids] })
      end
      
      # Apply customer filter
      if params[:customer_ids].present?
        product_data = product_data.where(orders: { customer_id: params[:customer_ids] })
      end
      
      product_data = product_data.order('total_value DESC')
      product_data = product_data.limit(10)
      
      @chart_data = product_data.map { |p| [p.name, p.total_value.to_f] }
      @chart = [{ name: 'Value (€)', data: @chart_data.to_h }]
      
      @table_data = product_data.map.with_index(1) do |p, index|
        {
          rank: index,
          product_name: p.name,
          value: p.total_value.to_f
        }
      end
      
      @grand_total = @table_data.sum { |p| p[:value] }
      
      render partial: 'most_profitable_products'
    end

    # Most Profitable Products (by value) - TABLE
    def most_profitable_products_table
      product_data = Product
        .where(is_final_product: true)
        .joins(demand_line_items: :order)
        .where(orders: { 
          duedate: (params[:since] + @current_company.working_day_hours_shifting.hours)..(params[:till] + @current_company.working_day_hours_shifting.hours)
        })
        .select('products.id, products.name, SUM(demand_line_items.total_sell_price) as total_value')
        .group('products.id, products.name')
        .having('SUM(demand_line_items.total_sell_price) > 0')
      
      # Apply product filter
      if params[:product_ids].present?
        product_data = product_data.where(products: { id: params[:product_ids] })
      end
      
      # Apply customer filter
      if params[:customer_ids].present?
        product_data = product_data.where(orders: { customer_id: params[:customer_ids] })
      end
      
      product_data = product_data.order('total_value DESC')
      product_data = product_data.limit(10)
      
      @table_data = product_data.map.with_index(1) do |p, index|
        {
          rank: index,
          product_name: p.name,
          value: p.total_value.to_f
        }
      end
      
      @grand_total = @table_data.sum { |p| p[:value] }
      
      render partial: 'most_profitable_products_table'
    end

    # ========== END OF TABLE-ONLY ACTIONS ==========

    private

    def find_formula
      @energy_formula = Formula.find_by(formula_type: 'Energy')&.formula
    end

    def execute_energy_fromula
      instance_eval(@energy_formula) if @energy_formula
    end

    def prepare_orders_table_data(type = 'quantity')
      field = type == 'quantity' ? :quantity : :total_sell_price
      
      # Base query
      query = User.undeleted_user
        .joins("LEFT JOIN orders ON orders.ordered_by_id = users.id AND orders.ordered_by_type = 'User'")
        .joins("LEFT JOIN demand_line_items ON demand_line_items.order_id = orders.id")
        .joins("LEFT JOIN products ON products.id = demand_line_items.product_id")
        .where(orders: { 
          duedate: (params[:since] + @current_company.working_day_hours_shifting.hours)..(params[:till] + @current_company.working_day_hours_shifting.hours),
          products: { is_final_product: true }
        })
      
      # Apply product filter
      if params[:product_ids].present?
        query = query.where(products: { id: params[:product_ids] })
      end
      
      # Apply customer filter
      if params[:customer_ids].present?
        query = query.where(orders: { customer_id: params[:customer_ids] })
      end
      
      users_data = query
        .group('users.id', "CONCAT(users.firstname, ' ', users.lastname)")
        .sum("demand_line_items.#{field}")
        .map { |(user_id, user_name), total| { user_name: user_name, total: total } }
        .sort_by { |item| -item[:total] }
      
      {
        users_summary: users_data,
        grand_total: users_data.sum { |u| u[:total] }
      }
    end
  end
end