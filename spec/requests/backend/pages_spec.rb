require 'rails_helper'

describe 'Pages', type: 'request' do
  include SpecHelpers

  around(:each) do |example|
    setup_account_and_sign_in
    Apartment::Tenant.switch(@current_company.subdomain) do
      example.run
    end
  end

  before do
    host! "#{@current_company.subdomain}.lvh.me"
  end

  describe 'GET #index' do
    it 'returns a successful response' do
      get root_path
      expect(response).to be_successful
    end
  end
end
