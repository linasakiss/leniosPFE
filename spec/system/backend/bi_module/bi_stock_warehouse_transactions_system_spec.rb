require 'rails_helper'

RSpec.describe 'BI stock warehouse transactions', type: :system, js: true do
  include SpecHelpers
  include BiHelper

  before do
    setup_account_and_sign_in
    seed_warehouse
    seed_warehouse_products
    seed_machine
    seed_customer
    seed_order(@customer)
    @user.add_role(:production_admin)
    @products = Array.new(2) { seed_product }
    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to test bi stock warehouse products' do
    visit automation_settings_path

    check 'company[production_auto_sync_final_products_stock]', allow_label_click: true
    check 'company[production_auto_sync_raw_material_stock]', allow_label_click: true

    sleep(1)
    Apartment::Tenant.switch(@current_company.subdomain) do
      Production.create(user_id: @user.id, machine: @machine, product_id: @products[0].id, quantity: 100, duration: 2.0, order_id: @order.id)
    end
    sleep(1)
    visit bi_stock_warehouses_path

    fill_in 'since', with: Time.zone.now
    fill_in 'till', with: Time.zone.now
    click_on(@products[0].name, wait: 3)
    click_on(@products[0].name, wait: 3)
    using_wait_time 5 do
      expect(page).to have_text(@products[0].name, wait: 3)
      expect(page).to have_text('100', wait: 3)
      expect(page).to have_text(@warehouse.name, wait: 3)
      expect(page).to have_text(@user.full_name, wait: 3)
    end
  end
end
