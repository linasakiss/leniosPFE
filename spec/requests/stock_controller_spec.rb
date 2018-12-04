require 'rails_helper'

describe 'Stock', type: 'request' do
  before do
    @user = create(:user)
    @current_company = @user.companies.first
    host! "#{@current_company.subdomain}.example.com"
    sign_in @user
  end
end
