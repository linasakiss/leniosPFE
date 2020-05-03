class SupplyController < BackendController
  layout 'backend'

  before_action :check_company_type, :check_supply_permissions!

  private

  def check_company_type
    redirect_to root_path unless @current_company.company_type.supply
  end
end
