require 'rails_helper'

RSpec.describe 'Productions management', type: :system do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_operation_machine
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
end
