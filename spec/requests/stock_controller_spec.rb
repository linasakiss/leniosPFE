require 'rails_helper'

describe 'Stock', type: 'request' do
  include SpecHelpers

  around(:each) do |example|
    setup_account_and_sign_in
    Apartment::Tenant.switch(@current_company.subdomain) do
      example.run
    end
  end

  describe 'expect layout to be backend' do
    it 'returns a layout backend' do
      host! "#{@current_company.subdomain}.lvh.me"
      create(:warehouse)
      get warehouses_path
      expect(response).to render_template(:index, layout: :backend)
    end
  end
end
