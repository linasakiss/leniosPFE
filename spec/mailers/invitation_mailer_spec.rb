require "rails_helper"

RSpec.describe InvitationMailer, type: :mailer do
  include SpecHelpers

  around(:each) do |example|
    setup_account
    Apartment::Tenant.switch(@current_company.subdomain) do
      example.run
    end
  end

  before do
    setup_account_and_sign_in
    @user = create(:user)
    @supplier = create(:supplier)
    @customer = create(:customer)
    @portal = Portal.create(supplier_id: @supplier.id, customer_id: @customer.id, supplier_customer_id: @customer.uuid)
    @portal_user = PortalUser.create(portal_id: @portal.id, user_uuid: @user.uuid, password: Faker::Internet.password)
  end

  describe 'instructions' do
    it 'renders the mail' do
      @mail = InvitationMailer.portal_invitation(@portal_user.id).deliver_now
      expect(@mail.subject).to eq( "#{@portal.supplier.name} invites you!")
      expect(@mail.to).to eq([@user.email])
      expect(@mail.body.encoded).to match(@portal.link)
      expect(@mail.body.encoded).to match(@portal_user.user.email)
      expect(@mail.body.encoded).to match(@portal_user.password)
    end
  end
end

