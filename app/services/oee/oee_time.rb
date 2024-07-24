module Oee
  class OeeTime
    def initialize(current_company, machine, filter_params = {}, compare = false)
      @current_company = current_company
      @machine = machine
      @filter_params = filter_params
      @compare = compare
    end

    def oee
      (((quantity.to_f * (1 / cycle_time.to_f)) / (planned_opening_time * 60)) * 100).round(2)
    end

    private

    def planned_opening_time
      tot = @compare ? total_opening_time(@filter_params[:compared_since], @filter_params[:compared_till]) : total_opening_time(@filter_params[:since], @filter_params[:till])
      if @filter_params['shift_id']
        shift = Shift.undeleted_shift.find(@filter_params['shift_id'].to_i)
        @filter_params[:since] = @filter_params[:since].to_time if @filter_params[:since].is_a?(Date)
        days_number = (((@filter_params[:till] - @filter_params[:since]) / 3600) / 24).round
        tot = days_number * shift.duration
      end
      tot - @machine.downtimes.planned.filtred_params(@filter_params).sum(:duration)
    end

    def quantity
      @machine.productions.filtred_params(@filter_params).sum(:quantity)
    end

    def cycle_time
      @machine.operations_machines.find_by(machine: @machine)&.unit_per_minute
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
  end
end
