module PortalCore
  module PortalUser
    class CreationService < ApplicationService
      def initialize(portal, portal_user_params)
        super()
        @portal = portal
        @portal_user_params = portal_user_params
      end

      def call
        ActiveRecord::Base.transaction do
          Apartment::Tenant.switch(@portal.customer.subdomain) do
            @user = User.undeleted_user.find_or_initialize_by(@portal_user_params)
            if @user.id.blank?
              @invite_password = Generator::Password.random
              @user.password = @invite_password
              @user.password_changed = false
              @user.add_role(:supply)
              @user.language = 'fr'
              @user.pending = true if User.undeleted_user.active.any? # !SECURITY! Set user as pending if the company has active users
              unless @user.save
                add_error @user.errors.full_messages.join(', ')
                return self
              end
            end
          end
          @portal_user = @portal.portal_users.new(user_uuid: @user.uuid, password: @invite_password)
          unless @portal_user.save
            add_error @portal_user.errors.full_messages.join(', ')
            return self
          end
        end
        @portal_user
      end
    end
  end
end
