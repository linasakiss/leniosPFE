module Bi
  class ReportsController < BiController
    before_action :find_formula, only: %i[daily_energy ratio_daily_consumed_electricity]

    def daily_orders_value
      demand_line_item_by_day = DemandLineItem.includes(:order).where({ orders: { duedate: (params[:since] + @current_company.working_day_hours_shifting.hours)..(params[:till] + @current_company.working_day_hours_shifting.hours) } }).group_by { |demand_line_item| demand_line_item.order.duedate.to_date }
      @data = demand_line_item_by_day.map { |date, demand_line_items| [date, demand_line_items.sum(&:total_sell_price)] }
      
      # Prepare daily orders table data
      @daily_orders_table = demand_line_item_by_day.map do |date, demand_line_items|
        {
          date: date.strftime('%Y-%m-%d'),
          total_value: demand_line_items.sum(&:total_sell_price),
          order_count: demand_line_items.map(&:order_id).uniq.count,
          item_count: demand_line_items.count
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
      @chart_data = Product.includes(demand_line_items: :order)
        .where(products: { is_final_product: true })
        .where(demand_line_items: { orders: { duedate: (params[:since] + @current_company.working_day_hours_shifting.hours)..(params[:till] + @current_company.working_day_hours_shifting.hours) } })
        .map do |product|
          {
            name: product.name,
            data: DemandLineItem.includes(:order)
              .joins("LEFT OUTER JOIN users ON users.id = orders.ordered_by_id AND orders.ordered_by_type = 'User'")
              .where(product_id: product.id)
              .filtred_params(params)
              .group('CONCAT(users.firstname, users.lastname)')
              .sum(:quantity),
            stack: 'stack 1'
          }
        end
      
      # Prepare table data for quantity
      @table_data = prepare_orders_table_data('quantity')
      @chart = @chart_data
      
      render partial: 'orders_per_user'
    end

    def orders_per_user_value
      @chart_data = Product.includes(demand_line_items: :order)
        .where(products: { is_final_product: true })
        .where(demand_line_items: { orders: { duedate: (params[:since] + @current_company.working_day_hours_shifting.hours)..(params[:till] + @current_company.working_day_hours_shifting.hours) } })
        .map do |product|
          {
            name: product.name,
            data: DemandLineItem.includes(:order)
              .joins("LEFT OUTER JOIN users ON users.id = orders.ordered_by_id AND orders.ordered_by_type = 'User'")
              .where(product_id: product.id)
              .filtred_params(params)
              .group('CONCAT(users.firstname, users.lastname)')
              .sum(:total_sell_price),
            stack: 'stack 1'
          }
        end
      
      # Prepare table data for value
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

    private

    def find_formula
      @energy_formula = Formula.find_by(formula_type: 'Energy')&.formula
    end

    def execute_energy_fromula
      instance_eval(@energy_formula) if @energy_formula
    end

    def prepare_orders_table_data(type = 'quantity')
  field = type == 'quantity' ? :quantity : :total_sell_price
  
  users_data = User.undeleted_user
    .joins("LEFT JOIN orders ON orders.ordered_by_id = users.id AND orders.ordered_by_type = 'User'")
    .joins("LEFT JOIN demand_line_items ON demand_line_items.order_id = orders.id")
    .joins("LEFT JOIN products ON products.id = demand_line_items.product_id")
    .where(orders: { 
      duedate: (params[:since] + @current_company.working_day_hours_shifting.hours)..(params[:till] + @current_company.working_day_hours_shifting.hours),
      products: { is_final_product: true }
    })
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