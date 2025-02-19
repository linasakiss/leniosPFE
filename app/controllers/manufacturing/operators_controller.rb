module Manufacturing
  class OperatorsController < ManufacturingController
    before_action :find_shift, only: %i[edit update destroy]

    def index
      @operators = Operator.undeleted_operator.includes(:function, :machines)
    end

    def new
      @operator = Operator.new
    end

    def edit; end

    def create
      @operator = Operator.new(shift_params)
      if @operator.save
        redirect_to operators_path
      else
        render :new
      end
    end

    def update
      if @operator.update(shift_params)
        redirect_to operators_path
      else
        render :edit
      end
    end

    def destroy
      if @operator.soft_delete
        redirect_to operators_path
      else
        render :index
      end
    end

    private

    def shift_params
      params.require(:operator).permit(:full_name, :function_id, :number, :hourly_labor_cost, machine_ids: [])
    end

    def find_shift
      @operator = Operator.find(params[:id])
    end
  end
end
