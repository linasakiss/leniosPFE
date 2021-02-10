module Admin
  class CompaniesController < AdminController
    before_action :find_company, only: %i[show edit update]
    before_action :find_company_types
    around_action :choose_tenant, only: [:show]

    def new
      @company = Company.new
    end

    def index
      @companies = Company.all
    end

    def create
      @company = Company.new(company_params)
      if @company.save
        redirect_to admin_company_path(@company), notice: 'société créée avec succès'
      else
        render 'new', alert: 'une erreur a eu lieu'
      end
    end

    def show
      @subscriptions = Subscription.where(company_id: params[:id])
      @employees = User.all
    end

    def edit; end

    def update
      if @company.update(company_params)
        redirect_to admin_company_path(@company), notice: 'société mise a jour avec succès'
      else
        render 'edit', alert: 'une erreur a eu lieu'
      end
    end

    private

    def company_params
      params.require(:company).permit(:company_type_id, :name, :description, :subdomain, :locale_lang, :email, :phone_number, :address, :manufacturing_operator_view_feature)
    end

    def find_company
      @company = Company.find(params[:id])
    end

    def find_company_types
      @companie_types = CompanyType.all
    end
  end
end
