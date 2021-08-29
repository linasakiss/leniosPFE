module SmartPlanner
  class StockLevels
    def initialize(product, time_range = Time.zone.today + 1.month)
      @product = product
      @time_range = time_range
    end

    def estimate_by_day!
      estimated_stock_levels_by_day = estimate_stock_levels_by_day!
      split_values_in_negatives_and_postives!(estimated_stock_levels_by_day)
    end

    def planned
      @planned ||= dates_array.each_with_object({}) { |date, planned| planned[date] = planned_workorders_by_day.fetch(date, 0) }
    end

    def demand
      @demand ||= dates_array.each_with_object({}) { |date, demand| demand[date] = demand_workorders_by_day.fetch(date, 0) }
    end

    def planned_workorders_by_day
      @planned_workorders_by_day ||= @product.planned_workorders.where('estimated_finish_datetime <= ?', @time_range).group_by_day(:estimated_finish_datetime).sum(:quantity)
    end

    def demand_workorders_by_day
      @demand_workorders_by_day ||= @product.demand_line_items.internal_open.where('duedate <= ?', @time_range).group_by_day(:duedate).sum(:quantity)
    end

    private

    def estimate_stock_levels_by_day!
      estimated_stock_levels_by_day = demand_vs_planned.each_with_object({}) do |(k, v), memo|
        last = memo.values.last || @product.quantity
        memo[k] = last + v
      end

      last_quantity = estimated_stock_levels_by_day.values.last || @product.quantity

      estimated_stock_levels_by_day[Time.zone.today] = @product.quantity unless estimated_stock_levels_by_day[Time.zone.today]
      estimated_stock_levels_by_day[@time_range] = last_quantity unless estimated_stock_levels_by_day[@time_range]
      estimated_stock_levels_by_day
    end

    def dates_array
      @dates_array ||= planned_workorders_by_day.keys + demand_workorders_by_day.keys
    end

    def demand_vs_planned
      @demand_vs_planned ||= dates_array.each_with_object({}) { |date, demand_vs_planned| demand_vs_planned[date] = planned_workorders_by_day.fetch(date, 0) - demand_workorders_by_day.fetch(date, 0) }
    end

    def split_values_in_negatives_and_postives!(grouped_hash)
      positive = {}
      negative = {}

      grouped_hash.each do |k, v|
        if v.positive?
          positive[k] = v
          negative[k] = 0
        else
          negative[k] = v if v.negative?
          positive[k] = 0
        end
      end

      [positive, negative]
    end
  end
end
