module Backend
  class ScalesController < BackendController
    before_action :find_scale, only: %i[destroy edit update]

    def index
      @scales = Scale.includes(:machine).all.filtred_params(params)
    end

    def new
      @scale = Scale.new
      @machines = Machine.undeleted_machine
    end

    def create
      @scale = Scale.new(scale_params)
      @machines = Machine.undeleted_machine
      if @scale.save
        redirect_to scales_path
      else
        render :new, status: :unprocessable_entity
      end
    end

    def destroy
      if @scale.destroy
        redirect_to scales_path
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
      @machines = Machine.undeleted_machine
    end

    def update
      @machines = Machine.undeleted_machine
      if @scale.update(scale_params)
        redirect_to scales_path
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def scale_params
      params.require(:scale).permit(:name, :url, :machine_id)
    end

    private

    def find_scale
      @scale = Scale.find(params[:id])
    end
  end
end
