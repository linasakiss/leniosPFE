require 'rails_helper'

RSpec.describe 'Duplicated workorder', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    Apartment::Tenant.switch!(@current_company.subdomain)
    @user.add_role(:production_admin)
    seed_product
    seed_bom(product: @product)
    seed_customer
    seed_machine
    seed_order(@customer)
    @order.workorders.create(product: @product, quantity: 1298, user_id: @user.id)

    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to verify duplicate workorder' do
    Apartment::Tenant.switch!(@current_company.subdomain)

    workorder = @order.workorders.first

    visit production_board_path

    within '.workorders-cards' do
      click_on workorder.product.name
    end

    sign_in @user
    sleep(0.5)

    expect(page).to have_selector('a.collapsible-header')

    find('#collapsible_duplicate').click

    expect(workorder.quantity / 2).to eq(649.0)

    click_button('Dupliquer')

    visit production_board_path

    new_workorder = Workorder.last
    expect(new_workorder.product).to eq(workorder.product)

    new_quantity = workorder.quantity / 2
    expect(new_workorder.quantity).to eq(new_quantity)
  end

  it 'allows verifying workorder quantity adjustment upon duplication' do
    Apartment::Tenant.switch!(@current_company.subdomain)

    workorder = @order.workorders.first
    original_quantity = workorder.quantity
    duplicate_quantity = 298

    visit production_board_path

    within '.workorders-cards' do
      click_on workorder.product.name
    end
    sign_in @user
    find('#collapsible_duplicate').click

    fill_in 'workorder[quantity]', with: duplicate_quantity

    expect(page).to have_button('Dupliquer')
    click_button('Dupliquer')

    Apartment::Tenant.switch!(@current_company.subdomain)
    visit production_board_path

    new_workorder = Workorder.first
    new_quantity = original_quantity - duplicate_quantity
    expect(new_workorder.quantity).to eq(new_quantity)
  end
end
