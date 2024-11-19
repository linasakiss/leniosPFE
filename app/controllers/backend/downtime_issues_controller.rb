module Backend
  class DowntimeIssuesController < BackendController
    before_action :check_admin_permissions!
    before_action :set_downtime_issue, only: %i[show edit update destroy]

    def index
      @downtime_issues = DowntimeIssue.filtred_params(params).order(:sort).paginate(page: params[:page], per_page: 50)
      respond_to do |format|
        format.html
        format.json do
          downtime_issues = DowntimeIssue.where(downtime_category_id: params[:category_id]).map do |issue|
            { id: issue.id, safe_name: issue.safe_name }
          end
          render json: downtime_issues
        end
      end
    end

    def edit
      # @downtime_issue = DowntimeIssue.new
    end

    def update
      @downtime_issue = DowntimeIssue.find(params[:id])
      respond_to do |format|
        if @downtime_issue.update(downtime_issue_params)
          format.html { redirect_to downtime_issues_path, notice: t('.updated') }
          format.json { render :show, status: :ok, location: @downtime_issue }
        else
          format.html { render :edit }
          format.json { render json: @downtime_issue.errors, status: :unprocessable_entity }
        end
      end
    end

    def new
      @downtime_issue = DowntimeIssue.new
    end

    def create
      @downtime_issue = DowntimeIssue.new(downtime_issue_params)
      @downtime_issue.name.strip if @downtime_issue.name.present?
      respond_to do |format|
        if @downtime_issue.save
          format.html { redirect_to downtime_issues_path, notice: t('.notice') }
          format.json { render :show, status: :created, location: downtime_issues_path }
        else
          format.html { render :new }
          format.json { render json: @downtime_issue.errors, status: :unprocessable_entity }
        end
      end
    end

    def show
      @downtime_issue = DowntimeIssue.find(params[:id])
    end

    def destroy
      @downtime_issue.destroy
      respond_to do |format|
        format.html { redirect_to downtime_issues_url, notice: t('.destroyed') }
        format.json { head :no_content }
      end
    end

    private

    def set_downtime_issue
      @downtime_issue = DowntimeIssue.find(params[:id])
    end

    def downtime_issue_params
      params.require(:downtime_issue).permit(:name, :text, :oee_type, :rate, :sort, downtime_issue_configs_attributes: %i[id machine_id duration _destroy])
    end
  end
end
