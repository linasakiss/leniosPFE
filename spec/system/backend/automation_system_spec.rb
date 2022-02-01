require 'rails_helper'

RSpec.describe 'test for automation settings', type: :system, js: true do
  include SpecHelpers
  before do
    setup_account_and_sign_in
    seed_warehouse
    seed_warehouse_products
    seed_machine
    seed_customer
    @user.add_role(:production_admin)
    seed_order(@customer)

    @products = Array.new(2) { seed_product }

    @components = Array.new(2)

    Apartment::Tenant.switch(@current_company.subdomain) do
      (0...@components.length).each do |index|
        @components[index] = create(:raw_material)
      end

      @association = seed_association(component_id: @components[0].id, final_product_id: @products[0].id, proportion: 10, wastable: true, variable_consumption: false, unit: 'pcs')
    end
    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to test automation test for production' do
    visit automation_settings_path

    check 'company[production_auto_sync_final_products_stock]', allow_label_click: true

    check 'company[production_auto_sync_raw_material_stock]', allow_label_click: true

    Production.create(user_id: @user.id, machine: @machine, product_id: @products[0].id, quantity: 100, duration: 2.0, order_id: @order.id)

    visit warehouse_path(@warehouse.id)
    sleep(2)

    expect(page).to have_text('100') # production quantity
    expect(page).to have_text('-1 000') # raw materials quantity
  end
end
