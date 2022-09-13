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

      @association = seed_association(component_id: @component.id, final_product_id: @product.id, proportion: 10, wastable: true, variable_consumption: false, unit: 'pcs')
    end
    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to test automation settings _transactions_ for production' do
    visit automation_settings_path

    check 'company[production_auto_sync_final_products_stock]', allow_label_click: true

    check 'company[production_auto_sync_raw_material_stock]', allow_label_click: true

    sleep(1)

    Apartment::Tenant.switch(@current_company.subdomain) do
      Production.create(user_id: @user.id, machine: @machine, product_id: @product.id, quantity: 100, duration: 2.0)
    end

    visit warehouse_path(@warehouse.id)
    sleep(2)
    expect(page).to have_text('100', wait: 3) # production quantity
    expect(page).to have_text('-1 000', wait: 3) # raw materials quantity
  end

  it 'enables me to edit the production_quantity' do
    visit automation_settings_path

    check 'company[production_auto_sync_final_products_stock]', allow_label_click: true

    Apartment::Tenant.switch(@current_company.subdomain) do
      Production.create(user_id: @user.id, machine: @machine, product_id: @product.id, quantity: 100, duration: 2.0)
    end

    sleep(0.5)

    host! "http://#{@current_company.subdomain}.lvh.me"

    visit productions_path

    click_on 'edit'

    fill_in 'production[quantity]', with: 90

    click_button 'commit'

    expect(page).to have_text('La Production a été modifiée avec succès')

    visit warehouse_path(@warehouse.id)

    expect(page).to have_text('90', wait: 3) # production quantity
  end
end
