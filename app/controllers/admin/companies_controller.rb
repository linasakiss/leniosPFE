module Admin
  class CompaniesController < AdminController
    before_action :find_company, only: [:show]
    before_action :find_company_types

    def new
      @company = Company.new
    end

    def index
      @companies = Company.all
    end

    def create
      @company = Company.new(company_params)
      if @company.save
        redirect_to admin_companies_path, notice: 'Companie créé avec succès'
      else
        render 'new', alert: 'une erreur a eu lieu'
      end
    end

    def show; end

    def edit; end

    def update; end

    private

    def company_params
      params.require(:company).permit(:company_type_id, :name, :description, :subdomain)
    end

    def find_company
      @company = Company.find(params[:id])
    end

    def find_company_types
        @companie_types = CompanyType.all
    end
  end
end
