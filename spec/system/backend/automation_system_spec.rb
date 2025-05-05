require 'rails_helper'

RSpec.describe 'test for automation settings', type: :system, js: true do
  include SpecHelpers
  before do
    setup_account_and_sign_in
    seed_warehouse
    seed_warehouse_products
    seed_machine
    @user.add_role(:production_admin)

    Apartment::Tenant.switch(@current_company.subdomain) do
      @component = create(:raw_material)
      seed_bom
      @bom.associations << seed_association(component_id: @component.id, final_product_id: @product.id, proportion: 10, wastable: true, variable_consumption: false, unit: 'pcs')
    end
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
    Apartment::Tenant.switch!(@current_company.subdomain)
    Delayed::Worker.delay_jobs = false
  end

  it 'enables me to test automation settings _transactions_ for production' do
    visit automation_settings_path

    check 'company[production_auto_sync_final_products_stock]', allow_label_click: true
    find('.select-dropdown.dropdown-trigger').click
    find('li', text: @warehouse.name).click

    check 'company[production_auto_sync_raw_material_stock]', allow_label_click: true
    find('#raw_material_default_warehouse_id').click
    find('li', text: @warehouse.name).click

    Apartment::Tenant.switch!(@current_company.subdomain)

    Production.create!(user_id: @user.id, machine: @machine, product_id: @product.id, bom_id: @bom.id, quantity: 100, duration: 2.0)

    expect(Production.count).to be > 0

    expect(Production.last.quantity).to eq(100)

    unless page.has_selector?('nav .user-profile', visible: true)
      sign_in @user
    end

    Apartment::Tenant.switch(@current_company.subdomain) do
      visit warehouse_path(@warehouse)
      expect(page).to have_text('100', wait: 3) # production quantity
      expect(page).to have_text('-1 000', wait: 3) # raw materials quantity
    end
  end

  it 'enables me to edit the production_quantity' do
    @current_company.update(production_auto_sync_final_products_stock: true, production_auto_sync_final_products_default_warehouse_id: @warehouse.id)

    Apartment::Tenant.switch(@current_company.subdomain) do
      Production.create(user_id: @user.id, machine: @machine, product_id: @product.id, bom_id: @bom.id, quantity: 100, duration: 2.0)

      Production.last.update(quantity: 90)
    end

    visit warehouse_path(@warehouse)

    expect(page).to have_text('90', wait: 3) # production quantity
  end
end
