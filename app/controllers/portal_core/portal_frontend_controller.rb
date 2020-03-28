module PortalCore
  class PortalFrontendController < BackendController
    layout 'backend'

    private

    def permit_user_access
      return redirect_to root_path, alert: 'Forbidden' unless @portal.portal_users.pluck(:user_uuid).include?(@current_user.uuid)
    end
  end
end
