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
    mail to: @user.email, subject: t('.confirmed').to_s
  end

  def rejected_order(portal_user_id, portal_order_id)
    @portal_user = PortalUser.find(portal_user_id)
    @portal = @portal_user.portal
    @user = @portal_user.user
    @portal_order = PortalOrder.find(portal_order_id)
    mail to: @user.email, subject: t('.rejected').to_s
  end

  def domain_changed(domain_was, domain)
    @domain_was = domain_was
    @domain = domain
    @company = Company.find_by(subdomain: domain)
    @users = Apartment::Tenant.switch(domain) { User&.undeleted_user }
    @users.each do |user|
      mail to: user.email, subject: "The domain #{@domain_was} was changes" if user&.email
    end
  end
end
