class PortalMailer < ApplicationMailer

	def portal_invitation(id)
    @portal_user = PortalUser.find(id)
    @portal = @portal_user.portal
    @user = @portal_user.user
    mail to: @user.email, subject: "#{@portal.supplier.name} invites you!"
  end

  def confirmed_order(portal_user_id, portal_order_id)
    @portal_user = PortalUser.find(portal_user_id)
    @portal = @portal_user.portal
    @user = @portal_user.user
    @portal_order = PortalOrder.find(portal_order_id)
		mail to: @user.email, subject: "#{t('.confirmed')}"
	end
end
