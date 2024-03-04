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

  it 'enable me to close internal workorder' do
    Apartment::Tenant.switch! @current_company.subdomain

    workorder = @order.workorders.first
    new_quantity = workorder.quantity - 10
    workorder.update(internal: true)
    seed_production(product_id: workorder.product.id, workorder_id: workorder.id, quantity: new_quantity)

    visit production_board_path

    within '.internal-workorders-cards' do
      click_on workorder.product.name
    end

    sleep(0.5)
    click_on 'check'
    accept_alert

    expect(page).to have_text(formatted_number(workorder.quantity))
    expect(page).to have_text(1)
    expect(page).to have_text(workorder.product.name)
    Apartment::Tenant.switch! @current_company.subdomain

    workorder.reload

    expect(workorder.produced_quantity).to eq(new_quantity)
    expect(workorder.quantity).to eq(new_quantity + 10)
    expect(workorder.status).to eq('completed')
    expect(workorder.machine_id).to eq(nil)
  end
end
