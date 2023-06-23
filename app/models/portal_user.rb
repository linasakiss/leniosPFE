class PortalUser < ApplicationRecord
  belongs_to :portal
  validates :user_uuid, presence: true, uniqueness: { scope: :portal, message: :has_already_user }
  has_many :comments, dependent: :destroy

  enum status: { 'invited' => 0, 'accepted' => 1 }

  def user
    Apartment::Tenant.switch(portal.customer.subdomain) do
      return User.find_by(uuid: user_uuid)
    end
  end

  def send_invitation_mail
    PortalMailer.portal_invitation(id).deliver_later
    update(status: 'invited')
  end
end
