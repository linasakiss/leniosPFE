module Backend
  class CompaniesController < BackendController
    def show
    end

    def edit
    end

    def update
    end

    private

    def company_params
      params.require(:company).permit(:name, :description)
    end
  end
end
