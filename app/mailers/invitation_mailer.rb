class InvitationMailer < ApplicationMailer

	def portal_invitation(id)
    @portal_user = PortalUser.find(id)
    @portal = @portal_user.portal
    @user = @portal_user.user
    mail to: @user.email, subject: "#{@portal.supplier.name} invites you!"
  end
end

