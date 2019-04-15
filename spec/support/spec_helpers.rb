module SpecHelpers
  include DeviseSpecHelpers

  def setup_account
    @user = create(:user)
    @current_company = @user.companies.first
    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  def setup_account_and_sign_in
    setup_account
    sign_in @user
  end
end
