class PortalUser < ApplicationRecord
  belongs_to :portal
  validates :user_uuid, presence: true, uniqueness: { scope: :portal, message: :has_already_user }

  def user
    Apartment::Tenant.switch(portal.customer.subdomain) do
      return User.find_by(uuid: user_uuid)
    end
  end

  def send_invitation_mail
    InvitationMailer.portal_invitation(self.id).deliver_later
  end
end


