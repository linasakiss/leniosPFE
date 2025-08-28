module Oee
  class OeeTime
    def initialize(current_company, machine = nil, filter_params = {}, compare = false)
      @current_company = current_company
      @machine = machine
      @filter_params = filter_params
      @compare = compare
    end

    def oee
      productions.sum { |production| (production.performance.to_f * production.duration / total_planned_opening_time).round(2) }
    end

    def productions_druration
      productions.sum(&:duration)
    end

    private

    def planned_opening_time
      total_planned_opening_time - @machine.downtimes.planned.filtred_params(@filter_params).sum(:duration)
    end

    def total_planned_opening_time
      @compare ? total_opening_time(@filter_params[:compared_since], @filter_params[:compared_till]) : total_opening_time(@filter_params[:since], @filter_params[:till])
    end

    def productions
      if @machine
        @machine.productions.filtred_params(@filter_params)
      else
        Production.filtred_params(@filter_params)
      end
    end

    def quantity
      productions.sum(&:quantity)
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
      opening_hours_per_day = if Shift.undeleted_shift.count == 1
                                Shift.undeleted_shift.first.duration
                              elsif @filter_params['shift_id']
                                Shift.undeleted_shift.find(@filter_params['shift_id'])&.duration.to_f
                              elsif Shift.undeleted_shift.count > 1
                                Shift.undeleted_shift.sum(&:duration)
                              else
                                @current_company.opening_hours_per_day
                              end
      time_diff_in_days * opening_hours_per_day
    end
  end
end
