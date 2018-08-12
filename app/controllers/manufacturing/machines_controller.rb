module Manufacturing
  class MachinesController < ManufacturingController
    before_action :find_machine, only: [:show, :edit, :update, :destroy]

    def index
      @machines = @current_company.machines.all
    end

    def show ;end

    def new
      @machine = @current_company.machines.new
    end

    def edit ;end

    def create
      @machine = @current_company.machines.new(machine_params)
      if @machine.save
        redirect_to @machine, notice: 'Machine créée avec succès'
      else
        render 'new', alert: 'une erreur a eu lieu'
      end
    end

    def update
      if @machine.update(machine_params)
        redirect_to @machine, notice: 'Machine mis a jour avec succès'
      else
        render 'edit', alert: 'une erreur a eu lieu'
      end
    end

    def destroy
      if @machine.destroy
        redirect_to machines_path, notice:'Machine supprimée avec succès'
      else
        redirect_to @machine, alert:'une erreur s\'est produite'
      end
    end

    private

    def find_machine
      @machine = @current_company.machines.find(params[:id])
    end

    def machine_params
      params.require(:machine).permit(:name, :description)
    end

  end
end
