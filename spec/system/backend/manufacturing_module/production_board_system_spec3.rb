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

  it 'enables me to launch a production + waste + operation' do
    seed_association(final_product: @product, bom: @bom, scrapable: true)

    visit production_board_path

    sign_in @user
    within find('.machines') do
      find('#stop-suspend-production').click
      find('#add-suspend-production').click
    end

    sleep(1)
    select @bom.name, from: 'production_bom_id'
    sleep(0.5)
    fill_in 'duration_hours', with: 1, visible: true
    fill_in 'duration_minutes', with: 30
    fill_in 'production[quantity]', with: 10.00
    fill_in 'production[wastes_attributes][0][quantity]', with: 5.3

    click_on 'Ajouter Production'

    # Go to productions index
    visit productions_path

    Apartment::Tenant.switch!(@current_company.subdomain)
    click_on Production.last.batch_number

    expect(page).to have_text('1 h 30 m')
    expect(page).to have_text('10')
    expect(page).to have_text(@product.name)
    expect(page).to have_text('5,3')
    expect(page).to have_text(@association.component.name)
    expect(page).to have_text('pcs')
  end
end
