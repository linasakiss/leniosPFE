module PortalCore
  module Backend
    class UsersController < PortalBackendController
      before_action :set_portal
      before_action :set_paper_trail_whodunnit

      def user_for_paper_trail
        current_user.email
      end

      def deleted_portal_users
        @portal = Portal.find_by(uuid: params[:portal_uuid])
        deleted_portal_users_versions = PaperTrail::Version.where(item_type: 'PortalUser', event: 'destroy')
        @deleted_portal_users = deleted_portal_users_versions.select { |deleted_portal_user| deleted_portal_user.reify if deleted_portal_user.reify.portal_id == @portal.id }
      end

      def history
        @portal_user = PortalUser.find(params[:id])
        @versions = @portal_user.versions.reverse
      end

      def deleted_portal_user
        version = PaperTrail::Version.find(params[:version_id])
        @portal_user = version.reify
        @versions = @portal_user.versions
      end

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
