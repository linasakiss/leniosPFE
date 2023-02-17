module Bi
  class ReportsController < BiController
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
      @chart = Product.includes(demand_line_items: :order).where(products: { is_final_product: true }).where(demand_line_items: { orders: { duedate: (params[:since])..(params[:till]) } }).map do |product|
        {
          name: product.name,
          data: DemandLineItem.includes(:order).joins("LEFT OUTER JOIN users ON  users.id = orders.ordered_by_id AND orders.ordered_by_type = 'User'").where(product_id: product.id).filtred_params(params).group('CONCAT(users.firstname, users.lastname)').sum(:quantity),
          stack: 'stack 1'
        }
      end

      render partial: 'orders_per_user'
    end

    def orders_per_user_value
      @chart = Product.includes(demand_line_items: :order).where(products: { is_final_product: true }).where(demand_line_items: { orders: { duedate: (params[:since])..(params[:till]) } }).map do |product|
        {
          name: product.name,
          data: DemandLineItem.includes(:order).joins("LEFT OUTER JOIN users ON  users.id = orders.ordered_by_id AND orders.ordered_by_type = 'User'").where(product_id: product.id).filtred_params(params).group('CONCAT(users.firstname, users.lastname)').sum(:total_sell_price),
          stack: 'stack 1'
        }
      end

      render partial: 'orders_per_user_value'
    end

    def productions_per_user
      @productions_per_user = User.produced_quantity_per_user(@current_company, params)

      render partial: 'productions_per_user'
    end

    def productions_per_machine
      @productions_per_machine = Machine.where.not(id: @current_company.reports_excluded_machine_ids.map(&:to_i)).each_with_object({}) do |machine, hash|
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
      goals = Goal.where(goal_timeframe: :monthly, month: params[:since].month, year: params[:since].year, goal_type: params[:goal_type])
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

      downtimes = Downtime.group_by_day(:end_datetime).filtred_params(params).sum(:duration)

      @downtimes = DowntimeIssue.joins(:downtimes).where(downtimes: { end_datetime: ((params[:since])..(params[:till])) }).uniq.map do |downtime_issue|
        data = downtimes.map do |k, _v|
          [l(k, format: :short), Downtime.where(end_datetime: ((k.beginning_of_day)..(k.end_of_day))).where(downtime_issue: downtime_issue).sum(:duration)]
        end
        {
          name: downtime_issue.safe_name,
          data: data
        }
      end
      render partial: 'daily_production'
    end

    def daily_productions_per_machine
      @daily_productions = Machine.all.map do |machine|
        { name: machine.name,
          data: machine.productions.joins(:product).where('products.is_final_product = ?', 'true').group_by_day(:date).filtred_params(params).sum(:quantity) }
      end

      render partial: 'daily_productions_per_machine'
    end

    def topdowntime
      downtimes = Downtime.joins(:downtime_issue).filtred_params(params).group('downtime_issues.id').sum(:duration)
      sorted_downtimes = downtimes.sort_by { |_k, v| v }[0..9].reverse.to_h

      @chart = Machine.all.map do |machine|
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
  end
end
