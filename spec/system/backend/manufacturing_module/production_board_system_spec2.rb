require 'rails_helper'

RSpec.describe 'Production board Feature', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    Apartment::Tenant.switch!(@current_company.subdomain)
    @user.add_role(:production_admin)
    seed_product
    seed_bom(product: @product)
    seed_customer
    seed_machine
    seed_area
    seed_function
    seed_operator
    seed_shift
    seed_operator_allocation
    seed_order(@customer)
    @order.workorders.create(product: @product, quantity: 1298, user_id: @user.id)
    @order.workorders.create(product: @product, quantity: 2020, user_id: @user.id, machine_id: @machine.id)

    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to add production without a workorder' do
    seed_machine

    seed_association(bom: @product.default_bom)
    visit production_board_path
    sign_in @user
    click_link 'Ajouter une production'

    fill_in 'production[quantity]', with: 1500
    fill_in 'duration_hours', with: 2
    fill_in 'duration_minutes', with: 30

    select @product.name, from: 'production_product_id'
    select @machine.name, from: 'production_machine_id'
    select @bom.name, from: 'production_bom_id'

    click_on id: 'submit-production'
    sleep 1
    visit '/productions/1'

    expect(page).to have_text(@product.name)
    expect(page).to have_text('1 500')
    expect(page).to have_text('2 h 30 m')
  end
end
