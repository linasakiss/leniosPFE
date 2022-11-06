require 'rails_helper'

RSpec.describe 'BI stock warehouse transactions', type: :system, js: true do
  include SpecHelpers
  include BiHelper

  before do
    setup_account_and_sign_in
    seed_warehouse
    seed_warehouse_products
    seed_customer
    seed_order(@customer)
    @user.add_role(:production_admin)
    Apartment::Tenant.switch(@current_company.subdomain) do
      @transaction = @warehouse.transactions.new(product_id: @product.id, user_id: @user.id, quantity: 100, transaction_type: 'in', note: 'test', order_id: @order.id, date: Time.zone.now, transactorable_type: 'User', transactorable_id: @user.id)
      @transaction.save
    end
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to test bi stock warehouse products' do
    visit bi_stock_warehouses_path

    fill_in 'since', with: Time.zone.now
    fill_in 'till', with: Time.zone.now

    click_on(@product.name, wait: 3)
    click_on(@product.name, wait: 3)
    using_wait_time 5 do
      expect(page).to have_text(@product.name, wait: 3)
      expect(page).to have_text('100', wait: 3)
      expect(page).to have_text(@warehouse.name, wait: 3)
      expect(page).to have_text(@user.full_name, wait: 3)
    end
  end
end
