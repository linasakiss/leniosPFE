module Manufacturing
  class ShiftsController < ManufacturingController
    before_action :find_shift, only: %i[edit update destroy]

    def index
      @shifts = Shift.undeleted_shift
      @functions = Function.undeleted_function
    end

    def new
      @shift = Shift.new
    end

    def edit; end

    def create
      @shift = Shift.new(shift_params)
      if @shift.save
        redirect_to shifts_path
      else
        render :new
      end
    end

    def update
      if @shift.update(shift_params)
        redirect_to shifts_path
      else
        render :edit
      end
    end

    def destroy
      if @shift.soft_delete
        redirect_to shifts_path
      else
        render :index
      end
    end

    private

    def shift_params
      params.require(:shift).permit(:name, :from, :to)
    end

    def find_shift
      @shift = Shift.find(params[:id])
    end
  end
end
