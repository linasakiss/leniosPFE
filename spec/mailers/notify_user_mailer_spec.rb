require "rails_helper"

RSpec.describe NotifyUserMailer, type: :mailer do
  include SpecHelpers

  before do
    setup_account
    setup_account_and_sign_in
    @company = @current_company
    @user = create(:user , company_id: @current_company.id)
  end

  describe 'instructions' do
    it 'renders the pending user mail' do
      Apartment::Tenant.switch(@current_company.subdomain) do
        @user.company_id = @current_company.id
        @user2 = create(:user , company_id: @current_company.id)
        @user2.company_id = @current_company.id
        @mail = NotifyUserMailer.pending_user(@user.id,@user2.id).deliver_now
        expect(@mail.subject).to eq( "Nouvel utilisateur en attente")
        expect(@mail.to).to eq([@user2.email])
      end
    end
  end
end
