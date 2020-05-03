module PortalCore
  class PortalBackendController < BackendController
    before_action :check_company_type, :check_portals_permissions!


    private

    def check_company_type
      redirect_to root_path unless @current_company.company_type.portals
    end

    def set_portal
      @portal = @current_company.portals.find_by(uuid: params[:portal_uuid])
      return redirect_to portals_path, alert: 'Forbidden' if @portal.nil?
    end
  end
end
