module Backend
  class CustomPropertiesController < BackendController
    before_action :check_admin_permissions!
    before_action :set_custom_property, only: %i[edit update destroy]

    def index
      @custom_properties = CustomProperty.ordered_by_position
    end

    def new
      @custom_property = CustomProperty.new
    end

    def edit; end

    def create
      @custom_property = CustomProperty.new(custom_property_params)

      if @custom_property.save
        redirect_to custom_properties_path, notice: t('.notice')
      else
        render :new
      end
    end

    def update
      if @custom_property.update(custom_property_params)
        redirect_to custom_properties_path, notice: t('.updated')
      else
        render :edit
      end
    end

    def destroy
      @custom_property.destroy
      redirect_to custom_properties_path, notice: t('.destroyed')
    end

    private

    def set_custom_property
      @custom_property = CustomProperty.find(params[:id])
    end

    def custom_property_params
      params.require(:custom_property).permit(:label, :related_model, :required, :field_type, :sort)
    end
  end
end
