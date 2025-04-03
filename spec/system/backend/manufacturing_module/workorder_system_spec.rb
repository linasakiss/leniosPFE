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

  it 'enables me to duplicate workorder' do
    Apartment::Tenant.switch!(@current_company.subdomain)

    workorder = @order.workorders.first

    visit production_board_path

    within '.workorders-cards' do
      click_on workorder.product.name
    end

    sign_in @user

    find('#collapsible_duplicate').click

    expect(workorder.quantity / 2).to eq(649.0)

    click_button('Dupliquer')

    sign_in @user

    visit production_board_path

    Apartment::Tenant.switch(@current_company.subdomain) do
      new_workorder = Workorder.last
      expect(new_workorder.product).to eq(workorder.product)

      new_quantity = workorder.quantity / 2
      expect(new_workorder.quantity).to eq(new_quantity)
    end
  end
end
