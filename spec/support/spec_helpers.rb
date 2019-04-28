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

  def seed_warehouse
    @warehouse = create(:warehouse, company: @current_company)
  end

  def seed_product
    @product = create(:final_product, company: @current_company)
  end

  def seed_warehouse_products
    @product = create(:product, company: @current_company)
    @warehouse.products << @product
  end

  def seed_customer
    @customer = create(:customer, company: @current_company)
  end
end
