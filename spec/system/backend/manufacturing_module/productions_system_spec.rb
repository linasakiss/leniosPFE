require 'rails_helper'

RSpec.describe 'Productions management', type: :system do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_product
    seed_machine
    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to create productions' do
    visit productions_path
    click_on 'add_circle_outline'

    fill_in 'production[quantity]', with: 4456
    fill_in 'production[duration]', with: 3
    fill_in 'production[date]',     with: Time.zone.now
    select @product.name, from: 'production_product_id'

    click_on id: 'submit-production'

    visit productions_path

    visit productions_path

    expect(page).to have_text(@product.name)
    expect(page).to have_text(4456)
    expect(page).to have_text(3)
    expect(page).to have_text(@machine.name)
  end

  it 'enables me to edit productions' do
    seed_production

    visit production_path(@production)

    expect(page).to have_text(@production.product.name)
    expect(page).to have_text(@production.quantity)
    expect(page).to have_text(@production.duration)
    expect(page).to have_text(@production.machine.name)

    click_on 'edit'

    fill_in 'production[quantity]', with: 32534
    fill_in 'production[duration]', with: 5
    select @product.name, from: 'production_product_id'

    click_on id: 'submit-production'

    expect(page).to have_text(@product.name)
    expect(page).to have_text(5)
    expect(page).to have_text(32534)
  end
end
