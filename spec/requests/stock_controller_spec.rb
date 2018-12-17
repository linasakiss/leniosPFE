require 'rails_helper'

describe 'Stock', type: 'request' do
  before do
    @user = create(:user)
    @current_company = @user.companies.first
    host! "#{@current_company.subdomain}.example.com"
    sign_in @user
  end

  describe 'expect layout to be backend' do
    it 'returns a layout backend' do
      get warehouses_path
      expect(response).to render_template(:index, layout: :backend)
    end
  end
end
