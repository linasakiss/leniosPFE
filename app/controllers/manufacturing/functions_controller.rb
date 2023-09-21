module Manufacturing
  class FunctionsController < ManufacturingController
    before_action :find_function, only: %i[edit update destroy]

    def new
      @function = Function.new
    end

    def edit; end

    def create
      @function = Function.new(function_params)
      if @function.save
        redirect_to shifts_path
      else
        render :new
      end
    end

    def update
      if @function.update(function_params)
        redirect_to shifts_path
      else
        render :edit
      end
    end

    def destroy
      if @function.soft_delete
        redirect_to shifts_path
      else
        render :index
      end
    end

    private

    def function_params
      params.require(:function).permit(:name, :reference)
    end

    def find_function
      @function = Function.find(params[:id])
    end
  end
end
