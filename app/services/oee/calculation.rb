module Oee
  class Calculation
    def initialize(current_company, machine, filter_params = {}, downtimes: [], productions: [], compare: false)
      @current_company = current_company
      @machine = machine
      @filter_params = filter_params
      @compare = compare
      @downtimes = downtimes
      @productions = productions
    end

    def performance
      return 0.0 if performance_available_time.zero?

      total = productions_performance_quality_rates.sum { |rate| rate[0].to_f * rate[1].to_f }
      (total / performance_available_time).round(2)
    end

    def quality
      return 0.0 if productions_total_quantity.zero?

      total = productions_performance_quality_rates.sum { |rate| rate[2].to_f * rate[3].to_f }
      (total / productions_total_quantity).round(2)
    end

    def availability
      return 0.0 if planned_opening_time.zero?

      ((available_time / planned_opening_time) * 100).round(2)
    end

    def oee
      ((performance * quality * availability) / 10000).round(2)
    end

    def occupency
      (performance / availability).round(2)
    end

    private

    def planned_opening_time
      tot = @compare ? total_opening_time(@filter_params[:compared_since], @filter_params[:compared_till]) : total_opening_time(@filter_params[:since], @filter_params[:till])

      planned_downtimes = @downtimes.select(&:planned)
      tot - planned_downtimes.map(&:duration).compact.sum(&:to_f)
    end

    def available_time
      affecting_downtimes = @downtimes.select { |d| !d.planned? && d.downtime_issue.rate && (0..100).cover?(d.downtime_issue.rate) && d.downtime_issue.rate < 100 }
      reduction = affecting_downtimes.sum { |d| d.duration * (100 - d.downtime_issue.rate) / 100.0 }
      planned_opening_time - reduction
    end

    def performance_available_time
      unplanned_downtimes = @downtimes.reject(&:planned)
      planned_opening_time - unplanned_downtimes.map(&:duration).compact.sum(&:to_f)
    end

    def beginning_of_month?(date)
      date.to_date.strftime('%Y-%m-%d') == ::Time.zone.now.at_beginning_of_month.strftime('%Y-%m-%d') # we need the to_date because of DateTime
    end

    def total_opening_time(since, till)
      time_diff_in_days = if till.today? && beginning_of_month?(since)
                            (Time.zone.now - Time.zone.now.beginning_of_month).to_f / 1.day
                          else
                            (till - since).to_f / 1.day
                          end

      time_diff_in_hours = time_diff_in_days * @current_company.opening_hours_per_day
      if @filter_params[:user_id].present?
        shift_duration = (@current_company.opening_hours_per_day / @current_company.number_of_shifts_per_day).to_i
        add_shift = (time_diff_in_days % 1).zero? ? 0 : shift_duration
        (time_diff_in_days.to_i * shift_duration) + add_shift
      else
        time_diff_in_hours
      end
    end

    def productions_performance_quality_rates
      @productions.map { |p| [p.performance, p.duration, p.quality, p.quantity] }
    end

    def productions_total_quantity
      productions_performance_quality_rates.sum { |rate| rate[3].to_f }
    end
  end
end
