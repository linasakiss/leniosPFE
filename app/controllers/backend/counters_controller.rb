module Backend
  class CountersController < BackendController
    def edit
      @counter = Counter.find(params[:id])
    end

    def update
      @counter = Counter.find(params[:id])
      if @counter.update(counter_params)
        redirect_to sensor_path
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def counter_params
      params.require(:counter).permit(:name, :machine_id, :uuid, :type, :sensor_type, :status)
    end
  end
end
