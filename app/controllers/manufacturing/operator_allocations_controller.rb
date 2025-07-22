module Manufacturing
  class OperatorAllocationsController < ManufacturingController
    before_action :find_operator_allocation, only: %i[edit update destroy]
    before_action :decorate_operator_allocation, only: %i[update]

    def index
      @custom_properties = CustomProperty.where(related_model: 'OperatorAllocation')
      @date = (params[:date]&.to_date || Time.current) + @current_company.working_day_hours_shifting.hours
      @operator_allocations = OperatorAllocation.where(shift_id: params[:shift_id], from: [@date.beginning_of_day..@date.end_of_day])
      params[:date] = @date
      if params[:area_id]
        @area = Area.find(params[:area_id])
        @operator_allocations = @operator_allocations.where(machine_id: @area&.machines&.pluck(:id)&.push(nil))
      end

      @new_allocations = []
      @shift = params[:shift_id].blank? ? Shift.current : Shift.find(params[:shift_id])
      team = Team.find_by(shift_id: params[:shift_id], area_id: params[:area_id])
      team&.team_resources&.each do |resource|
        created_allocations = @operator_allocations.joins(:operator_allocations_machines).where(function_id: resource.function_id, operator_allocations_machines: { machine_id: resource.machine_ids })
        Array.new([resource.number - created_allocations.count, 0].max) do |_i|
          @new_allocations << OperatorAllocation.new(machine_ids: resource.machine_ids, shift_id: params[:shift_id], function_id: resource.function_id, from: @shift.current_from, to: @shift.current_to)
        end
      end
    end

    def edit
      params[:date] = @operator_allocation.from
    end

    def create
      @operator_allocation = CustomPropertyDecorator.new(OperatorAllocation.new)
      @operator_allocation.assign_attributes(operator_allocation_params)

      @operator_allocation.from = @operator_allocation.from_on_date(params[:operator_allocation][:date])
      @operator_allocation.to = @operator_allocation.to_on_date(params[:operator_allocation][:date])
      @operator_allocation.to = @operator_allocation.to + 1.day if (@operator_allocation.to - @operator_allocation.from).negative?
      if @operator_allocation.save
        redirect_to operator_allocations_path(shift_id: @operator_allocation.shift_id, area_id: (@operator_allocation.area_id || params[:operator_allocation][:area_id]), date: @operator_allocation.from)
      else
        render 'new'
      end
    end

    def update
      if @operator_allocation.update(operator_allocation_params)
        @operator_allocation.from = @operator_allocation.from_on_date(params[:operator_allocation][:date])
        @operator_allocation.to = @operator_allocation.to_on_date(params[:operator_allocation][:date])
        @operator_allocation.to = @operator_allocation.to + 1.day if (@operator_allocation.to - @operator_allocation.from).negative?
        @operator_allocation.save
        redirect_to operator_allocations_path(shift_id: @operator_allocation.shift_id, area_id: (@operator_allocation.area_id || params[:operator_allocation][:area_id]), date: params[:operator_allocation][:date])
      else
        render 'edit'
      end
    end

    def destroy
      @operator_allocation.destroy
      redirect_to operator_allocations_path(shift_id: @operator_allocation.shift_id, area_id: params[:area_id])
    end

    private

    def find_operator_allocation
      @operator_allocation = OperatorAllocation.find(params[:id])
    end

    def operator_allocation_params
      params.require(:operator_allocation).permit(:operator_id, :function_id, :shift_id, :from, :to, :absent, *custom_properties, machine_ids: [])
    end

    def decorate_operator_allocation
      @operator_allocation = CustomPropertyDecorator.new(@operator_allocation)
    end

    def custom_properties
      CustomProperty.where(related_model: 'OperatorAllocation').pluck(:internal_name)
    end
  end
end
