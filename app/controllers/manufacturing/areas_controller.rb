module Manufacturing
  class AreasController < ManufacturingController
    before_action :find_area, only: %i[show edit update destroy]

    def index
      @areas = Area.all.filtred_params(params).order(:created_at)
    end

    def show; end

    def new
      @area = Area.new
    end

    def edit; end

    def create
      @area = Area.new(area_params)
      if @area.save
        redirect_to areas_path, notice: t('.notice')
      else
        render 'new', alert: t('.alert')
      end
    end

    def update
      if @area.update(area_params)
        respond_to do |format|
          format.html { redirect_to areas_path, notice: t('.notice') }
          format.js { render 'update' }
        end
      else
        render 'edit', alert: t('.alert')
      end
    end

    def destroy
      if @area.destroy
        redirect_to areas_path, notice: t('.notice')
      else
        redirect_to areas_path, alert: t('.alert')
      end
    end

    private

    def find_area
      @area = Area.find(params[:id])
    end

    def area_params
      params.require(:area).permit(:name, machine_ids: [])
    end

    def machine_params
      params.require(:machine).permit(:id, :name, :description)
    end
  end
end
