module Manufacturing
  class DowntimeCategoriesController < ManufacturingController
    before_action :find_downtime_category, only: %i[show edit update destroy]

    def index
      @downtime_categories = DowntimeCategory.all.filtred_params(params)
    end

    def show
      @downtimes = @downtime_category.downtimes.paginate(page: params[:page], per_page: 100)
    end

    def new
      @downtime_category = DowntimeCategory.new
    end

    def edit; end

    def create
      @downtime_category = DowntimeCategory.new(downtime_category_params)
      if @downtime_category.save
        redirect_to downtime_categories_path, notice: t('.notice')
      else
        render 'new', alert: t('.alert')
      end
    end

    def update
      if @downtime_category.update(downtime_category_params)
        respond_to do |format|
          format.html { redirect_to downtime_category_path(@downtime_category), notice: t('.notice') }
        end
      else
        redirect_to @downtime_category, alert: @downtime_category.errors.full_messages.join(', ')
      end
    end

    def destroy
      if @downtime_category.destroy
        redirect_to downtime_categories_path, notice: t('.notice')
      else
        redirect_to downtime_categories_path, alert: t('.alert')
      end
    end

    private

    def find_downtime_category
      @downtime_category = DowntimeCategory.find(params[:id])
    end

    def downtime_category_params
      params.require(:downtime_category).permit(:name, :planned, :is_maintenance, area_ids: [], downtime_issue_ids: [], downtime_issues_attributes: %i[id name])
    end
  end
end
