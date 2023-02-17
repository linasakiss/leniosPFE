module Goals
  class ProductionQuantity
    def initialize(goal)
      @goal = goal
    end

    def current_value
      @current_value ||= Production.includes(:product).filtred_params(filter_params).sum(:quantity)
    end

    def current_cumulative_value
      @current_cumulative_value ||= Production.includes(:product).filtred_params(cumulative_filter_params).sum(:quantity)
    end

    def last_year_value
      @last_year_value ||= Goal.where(year: @goal.year - 1, month: @goal.month, goalable_type: @goal.goalable_type, goalable_id: @goal.goalable_id, goal_type: 'production_quantity').first&.current_achievement || Production.includes(:product).filtred_params(last_year(filter_params)).sum(:quantity)
    end

    def last_year_cumulative_value
      @last_year_cumulative_value ||= Production.includes(:product).filtred_params(last_year(cumulative_filter_params)).sum(:quantity)
    end

    private

    def filter_params
      date_params.merge(goalable_params)
    end

    def cumulative_filter_params
      cumulative_date_params.merge(goalable_params)
    end

    def goalable_params
      params = {}
      case @goal.goalable_type
      when 'ProductCategory'
        params[:product_id] = @goal.goalable.products.pluck(:id)
      else
        raise 'Not Implemented'
      end
      params
    end

    def date_params
      params = {}
      params[:since] = case @goal.goal_timeframe.to_sym
                       when :daily
                         Time.zone.today.beginning_of_day
                       when :weekly
                         Time.zone.now.beginning_of_week
                       when :monthly
                         DateTime.new(@goal.year, @goal.month).beginning_of_month
                       when :yearly
                         Time.zone.now.beginning_of_year
                       else
                         Time.zone.beginning_of_day
                       end
      params[:till] = @goal.current? ? Time.zone.today.end_of_day : DateTime.new(@goal.year, @goal.month).end_of_month

      params
    end

    def cumulative_date_params
      {
        since: Time.zone.now.beginning_of_year,
        till: Time.zone.today.end_of_day
      }
    end

    def last_year_date_params
      {
        since: Time.zone.now.beginning_of_year,
        till: Time.zone.today.end_of_day
      }
    end

    def last_year(params)
      params[:since] = params[:since] - 1.year
      params[:till] = params[:till] - 1.year
      params
    end
  end
end
