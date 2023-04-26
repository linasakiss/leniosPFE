module Backend
  class EnergiesController < BackendController
    def edit
      @energy = Energy.find(params[:id])
    end

    def update
      @energy = Energy.find(params[:id])
      if @energy.update(energy_params)
        redirect_to sensor_path
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def energy_params
      params.require(:energy).permit(:name, :machine_id, :uuid, :type, :sensor_type, :status)
    end
  end
end
