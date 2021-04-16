require 'rails_helper'

RSpec.describe 'Productions management', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_product
    seed_machine
    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to create productions' do
    visit productions_path
    click_on 'Ajouter une Production'
    fill_in 'production[quantity]', with: 10.00
    fill_in 'duration_hours', with: 1
    fill_in 'duration_minutes', with: 30
    fill_in 'production[date]', with: Time.zone.now
    select @product.name, from: 'production_product_id'

    click_on id: 'submit-production'

    visit productions_path

    expect(page).to have_text(@product.name)
    expect(page).to have_text(10)
    expect(page).to have_text('1 h 30 m')
    expect(page).to have_text(@machine.name)
  end

  it 'enables me to edit productions' do
    seed_production

    visit production_path(@production)

    expect(page).to have_text(@production.product.name)
    expect(page).to have_text(formatted_number(@production.quantity))
    expect(page).to have_text(@production.machine.name)

    click_on 'edit'

    fill_in 'production[quantity]', with: 10.00
    fill_in 'duration_hours', with: 2
    fill_in 'duration_minutes', with: 30
    select @product.name, from: 'production_product_id'

    click_on id: 'submit-production'

    expect(page).to have_text(@product.name)
    expect(page).to have_text(10)
    expect(page).to have_text('2 h 30 m')
  end
end
