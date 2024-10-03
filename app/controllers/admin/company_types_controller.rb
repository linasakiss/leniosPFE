module Admin
  class CompanyTypesController < AdminController
    before_action :find_company_type, only: %i[show edit update]

    def new
      @company_type = CompanyType.new
    end

    def index
      @companie_types = CompanyType.all
    end

    def create
      @company_type = CompanyType.new(company_type_params)
      if @company_type.save
        redirect_to admin_company_types_path, notice: 'Type de Companie créé avec succès'
      else
        render 'new', alert: 'une erreur a eu lieu'
      end
    end

    def show; end

    def edit; end

    def update
      if @company_type.update(company_type_params)
        redirect_to admin_company_types_path, notice: 'Type de Companie mis a jour avec succès'
      else
        render 'new', alert: 'une erreur a eu lieu'
      end
    end

    private

    def company_type_params
      params.require(:company_type).permit(:name, :stock, :ordering, :expenses, :manufacturing, :supply, :portals, :iot, :quality_control)
    end

    def find_company_type
      @company_type = CompanyType.find(params[:id])
    end
  end
end
