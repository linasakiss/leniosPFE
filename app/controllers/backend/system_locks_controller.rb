module Backend
  class SystemLocksController < BackendController
    before_action :check_admin_permissions!

    def index; end

    def update
      @current_company.update(company_params)
    end

    private

    def company_params
      params.require(:company).permit(
        :system_lock_stock_postive_quantity,
        :system_lock_stock_orders_reservation
      )
    end
  end
end
