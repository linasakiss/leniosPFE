module PortalCore
  module Backend
    class UsersController < PortalBackendController
      before_action :set_portal

      def new
        @user = @portal.portal_users.new
      end

      def create
        @portal_user = PortalCore::PortalUser::CreationService.new(@portal, portal_user_params).call

        if @portal_user.errors.any?
          redirect_to portal_path(uuid: @portal.uuid), alert: @portal_user.errors.join(', ')
        else
          redirect_to portal_path(uuid: @portal.uuid), notice: t('.notice')
        end
      end

      def destroy
        @portal.portal_users.find(params[:id]).destroy
        redirect_to portal_path(uuid: @portal.uuid), notice: t('.notice')
      end

      def portal_invitation
        @portal_user = ::PortalUser.find(params[:user_id])
        if @portal_user
          @portal_user.send_invitation_mail
          redirect_to portal_path(uuid: @portal.uuid), notice: t('.notice')
        else
          redirect_to portal_path(uuid: @portal.uuid), alert: t('.alert')
        end
      end

      private

      def portal_user_params
        params.require(:portal_user).permit(:email)
      end
    end
  end
end

