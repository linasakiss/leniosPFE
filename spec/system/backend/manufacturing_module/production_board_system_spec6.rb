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

  it 'enables me to remove an internal workorder' do
    visit production_board_path

    click_link 'add_circle_outline'
    fill_in 'order[duedate]', with: 'Sep 30, 2020', wait: 3
    fill_in 'order[note]', with: 'note'
    find('select[name="order[workorders_attributes][0][product_id]"]').select(@product.name)
    fill_in 'order[workorders_attributes][0][quantity]', with: '5'
    click_button 'commit'

    Apartment::Tenant.switch!(@current_company.subdomain)
    sign_in @user
    @user.add_role(:administrator)
    find("##{dom_id(Workorder.last)}").click
    find('#delete').click
    accept_alert

    within '.internal-workorders-cards' do
      expect(page).to_not have_text('Qte. à produire : 5')
      expect(page).to_not have_text(@product.name)
      expect(page).to_not have_text('note')
      expect(page).to_not have_text('30 sept')
    end
  end
end
