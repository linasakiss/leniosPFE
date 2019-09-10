class OrderingController < BackendController
  before_action :check_company_type, :check_ordering_permissions!

  private

  def check_company_type
    redirect_to root_path unless @current_company.company_type.ordering
  end
end
