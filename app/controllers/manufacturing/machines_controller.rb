module Manufacturing
  class MachinesController < ManufacturingController
    before_action :find_machine, only: %i[show edit update destroy]

    def index
      @machines = Machine.all.filtred_params(params)
    end

    def show; end

    def new
      @machine = Machine.new
    end

    def edit; end

    def create
      @machine = Machine.new(machine_params)
      if @machine.save
        redirect_to @machine, notice: t('.notice')
      else
        render 'new', alert: t('.alert')
      end
    end

    def update
      if @machine.update(machine_params)
        redirect_to @machine, notice: t('.notice')
      else
        render 'edit', alert: t('.alert')
      end
    end

    def destroy
      if @machine.destroy
        redirect_to machines_path, notice: t('.notice')
      else
        redirect_to @machine, alert: t('.alert')
      end
    end

    private

    def find_machine
      @machine = Machine.find(params[:id])
    end

    def machine_params
      params.require(:machine).permit(:name, :description)
    end
  end
end
