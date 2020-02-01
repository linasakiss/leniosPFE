class ManufacturingController < BackendController
  before_action :check_company_type, :check_production_permissions!

  private

  def check_company_type
    redirect_to root_path unless @current_company.company_type.manufacturing
  end
end
