module Manufacturing
  class AreasController < ManufacturingController
    before_action :find_area, only: %i[show edit update destroy]

    def index
      @areas = Area.all.filtred_params(params).order(:sort, :created_at).includes(:machines)
    end

    def show; end

    def new
      @area = Area.new
    end

    def edit; end

    def create
      @area = Area.new
      @area.add_accessors_for_content_attributes

      if @area.update(area_params)
        redirect_to areas_path, notice: t('.notice')
      else
        render 'new', alert: t('.alert')
      end
    end

    def update
      if @area.update(area_params)
        respond_to do |format|
          format.html { redirect_to areas_path, notice: t('.notice') }
        end
      else
        render 'edit', alert: t('.alert')
      end
    end

    def destroy
      if @area.machines.any? || @area.teams.any?
        flash[:alert] = t('.alert')
      else
        @area.destroy
        flash[:notice] = t('.notice')
      end
      redirect_to areas_path
    end

    private

    def find_area
      @area = Area.find(params[:id])
    end

    def area_params
      params.require(:area).permit(
        :name,
        :reports_production_quantity,
        :reports_production_unit_weight,
        :reports_production_total_weight,
        :reports_production_labor_time,
        :reports_production_consumed_articles,
        :reports_production_global_waste,
        :reports_production_non_conformity_quantity,
        :reports_production_non_conformity_weight,
        *custom_properties,
        machine_ids: []
      )
    end

    def custom_properties
      CustomProperty.where(related_model: 'Production').pluck(:internal_name)
    end
  end
end
