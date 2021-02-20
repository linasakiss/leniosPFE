require "rails_helper"

RSpec.describe PortalMailer, type: :mailer do
  include SpecHelpers

  around(:each) do |example|
    setup_account
    Apartment::Tenant.switch(@current_company.subdomain) do
      example.run
    end
  end

  before do
    seed_company_type_public
    setup_account_and_sign_in
    @supplier = create(:supplier) 
    @customer = create(:customer)
    @user = create(:user)  
    @portal = PortalCore::Portal::CreationService.new(@current_company, supplier_id: @supplier.id, customer_id: @customer.id, supplier_customer_id: @customer.uuid, minimum_delivery_days: 15, interactive: true, show_global_status: true, show_stock: true, show_production_status: true).call
    @portal_user = PortalCore::PortalUser::CreationService.new(@portal, email: "rspec@gmail.com").call
  end

  describe 'instructions' do
    it 'renders the invitation mail' do 
      @mail = PortalMailer.portal_invitation(@portal_user.id).deliver_now

      expect(@mail.subject).to eq("#{@portal.supplier.name} invites you!")
      expect(@mail.to).to eq([@portal_user.user.email])
      expect(@mail.body.encoded).to match(@portal.link)
      expect(@mail.body.encoded).to match(@portal_user.user.email)
      expect(@mail.body.encoded).to match(@portal_user.password)
    end

    it 'render the confimer order mail ' do
      @portal_order = PortalOrder.create(portal: @portal)
      
      @mail = PortalMailer.confirmed_order(@portal_user.id, @portal_order.id).deliver_now

      expect(@mail.subject).to eq("Commande Confirmer")
      expect(@mail.to).to eq([@portal_user.user.email])
      expect(@mail.body.encoded).to match(@portal.supplier.name)
    end
  end
end
