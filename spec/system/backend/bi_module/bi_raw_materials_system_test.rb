require 'rails_helper'

RSpec.describe 'BI raw materials', type: :system, js: true do
  include SpecHelpers

  before do
    setup_production_account_and_sign_in
    seed_raw_material_product_category
    seed_customer
    seed_machine
    seed_wastes
    seed_order(@customer)

    @components = Array.new(2)
    @products = Array.new(2) { seed_product }
    Apartment::Tenant.switch(@current_company.subdomain) do
      (0...@components.length).each do |index|
        @components[index] = create(:raw_material, product_category: @product_category)
      end
      @association = seed_association(component_id: @components[0].id, final_product_id: @products[0].id, proportion: 4, wastable: true, variable_consumption: false, unit: 'pcs')
      @production = seed_production(date: Time.zone.now, duration: 2.0, quantity: 10, product_id: @products[0].id, defective_quantity: 2, order_id: @order.id)

      @wastes = seed_wastes(production_id: @production.id, product_id: @components[0].id, quantity: 2)
      @production.save
    end

    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to test bi raw materials view ' do
    visit bi_manufacturing_wastes_path

    fill_in 'since', with: Time.zone.now
    fill_in 'till', with: Time.zone.now

    expect(page).to have_text('50') # consummed quantity
    expect(page).to have_text('2') # waste quantity
    expect(page).to have_text('4') # % of wastes
  end
end
