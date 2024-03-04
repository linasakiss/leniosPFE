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

  it 'enables me to edit  quantity of internal  workorder' do
    visit production_board_path

    click_link 'add_circle_outline'
    fill_in 'order[duedate]', with: 'Sep 30, 2020'
    fill_in 'order[note]', with: 'note'
    find('select[name="order[workorders_attributes][0][product_id]"]').select(@product.name)
    fill_in 'order[workorders_attributes][0][quantity]', with: '500000'

    click_button 'commit'
    sign_in @user

    within '.internal-workorders-cards' do
      # find('#edit_workorder').click
      # find('.on_the_spot_editing').click
      # sleep(0.5)
      find('.best_in_place').click

      fill_in 'quantity', with: '199'
    end

    find('.internal-workorders-cards').click

    within '.internal-workorders-cards' do
      expect(page).to have_text('199')
    end
  end
end
