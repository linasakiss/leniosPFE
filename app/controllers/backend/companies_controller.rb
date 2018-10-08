module Backend
  class CompaniesController < BackendController
  def new
    @company = Company.new
  end

  def create
    @company = Company.build(company_params)
    if @company.save
  	 redirect_to admin_brainview_path, notice: 'Companie créé avec succès'
  	else
  	 render 'new', alert: 'une erreur a eu lieu'
    end
  end

  def show; end

  def edit; end

  def update;end

    private

    def company_params
      params.require(:company).permit(:name, :description, :subdomain)
    end
  end
end
