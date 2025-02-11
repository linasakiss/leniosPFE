module Backend
  class QualityDefectsController < BackendController
    before_action :check_admin_permissions!
    before_action :set_quality_defect, only: %i[edit update destroy quality_defect_type]
    before_action :previous_action, only: %i[edit create]

    def index
      @quality_defects = QualityDefect.filtred_params(params).order(created_at: :asc).paginate(page: params[:page], per_page: 50)
    end

    def new
      @quality_defect = QualityDefect.new
    end

    def show; end

    def quality_defect_type
      render json: { quality_defect_type: @quality_defect.quality_defect_type }
    end

    def create
      @quality_defect = QualityDefect.new(quality_defect_params)

      if @quality_defect.save
        redirect_to quality_defects_path, notice: t('.notice')
      else
        render :new
      end
    end

    def edit; end

    def update
      if @quality_defect.update(quality_defect_params)
        redirect_to quality_defects_path, notice: t('.notice')
      else
        render :edit, alert: t('.alert')
      end
    end

    def destroy
      if @quality_defect.destroy
        redirect_to quality_defects_path, notice: t('.notice')
      else
        redirect_to @quality_defect, alert: t('.alert')
      end
    end

    private

    def set_quality_defect
      @quality_defect = QualityDefect.find(params[:id])
    end

    def quality_defect_params
      params.require(:quality_defect).permit(:name, :quality_defect_type, :color, :criteria_type)
    end

    def previous_action
      session[:previous_action] = action_name
    end
  end
end
