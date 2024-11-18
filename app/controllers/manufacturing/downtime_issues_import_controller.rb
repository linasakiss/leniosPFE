module Manufacturing
  class DowntimeIssuesImportController < ManufacturingController
    before_action :set_current_company
    def new; end

    private

    def set_current_company
      @current_company = current_user.company
    end
  end
end
