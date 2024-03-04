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

  it 'enables me to edit an allocation' do
    visit edit_operator_allocation_path(@operator_allocation, @area.id, date: Time.zone.now)

    check 'absent-check', allow_label_click: true

    find('#operator-select').select(@operator.full_name)
    find('#function-select').select(@function.name)
    fill_in 'operator_allocation[from]', with: Time.zone.now + 1.hour
    fill_in 'operator_allocation[to]', with: Time.zone.now + 5.hours

    click_button 'commit'

    expect(page).to have_content(@operator.full_name)
    expect(page).to have_content(@function.name)
  end
end
