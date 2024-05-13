require 'rails_helper'

RSpec.describe 'Productions management', type: :system do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_operation_machines
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to edit productions' do
    seed_production(product: @operation_machine.operation.product, machine: @operation_machine.machine, defective_quantity: 100)

    visit production_path(@production)

    expect(page).to have_text(@production.product.name)
    expect(page).to have_text(formatted_number(@production.quantity))
    expect(page).to have_text(@production.machine.name)

    click_on 'edit'

    fill_in 'production[quantity]', with: 1500
    fill_in 'duration_hours', with: 2
    fill_in 'duration_minutes', with: 30
    select @operation_machine.operation.product.name, from: 'production_product_id'

    click_on id: 'submit-production'

    expect(page).to have_text(@operation_machine.operation.product.name)
    expect(page).to have_text('1 500')
    expect(page).to have_text('2 h 30 m')
    expect(page).to have_text('2 h 30 m')
    expect(page).to have_text('93.75 %') # Quality Rate
    expect(page).to have_text('64.0 %') # Performance Rate
  end

  it 'enables me to view deleted productions' do
    seed_production(product: @operation_machine.operation.product, machine: @operation_machine.machine, defective_quantity: 100, quantity: 50, user_weight: 10)

    visit production_path(@production)

    click_on 'delete'

    visit '/productions/deleted_productions'

    expect(page).to have_text(@operation_machine.operation.product.name)
    expect(page).to have_text('destroy')

    click_on 'history'
    expect(page).to have_text(@production.defective_quantity)
    expect(page).to have_text(@production.quantity)
    expect(page).to have_text(@production.user_weight)
    expect(page).to have_text(@operation_machine.machine.id)
    expect(page).to have_text('Supprimé')
  end

  it 'enables me to view add product from production form' do
    visit new_production_path

    click_on 'add_product'

    fill_in 'product[name]', with: 'prod1'

    click_on 'OK'

    visit '/products'

    expect(page).to have_text('prod1')
  end
end
RSpec.describe 'add operation', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to add operation from production form' do
    seed_product(is_final_product: true)
    seed_bom(product: @product)
    visit new_production_path

    select @product.name, from: 'production[product_id]'

    click_on 'add_operation'

    fill_in 'operation[name]', with: 'operation1'

    click_on 'OK'
    @operation = Operation.last
    Apartment::Tenant.switch! @current_company.subdomain do
      expect(Operation.last.name).to eq('operation1')
    end
  end
end
