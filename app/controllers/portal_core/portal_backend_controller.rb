module PortalCore
  class PortalBackendController < BackendController
    private

    def set_portal
      @portal = @current_company.portals.find_by(uuid: params[:portal_uuid])
      return redirect_to portals_path, alert: 'Forbidden' if @portal.nil?
    end
  end
end
