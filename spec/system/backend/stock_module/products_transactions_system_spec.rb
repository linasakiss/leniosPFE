require 'rails_helper'
require 'capybara/rspec'

RSpec.describe 'Products transactions management', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_warehouse
    seed_product
    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to add a transaction to a warehouse (product-->warehouse)' do
    visit '/products'

    click_on 'add_box'
    within "#in-product-#{@product.id}" do
      click_on @warehouse.name.to_s
    end
    within find('#modal-transaction') do
      fill_in 'transaction[quantity]', with: '120'
      fill_in 'transaction[date]', with: I18n.l(Time.zone.today, format: :long)
      click_button 'Entrée en stock'
    end

    expect(page).to have_text('120.0')
    visit  products_navigator_path(@product)
    click_on 'Mouvements Stock'
    expect(page).to have_text(I18n.l(DateTime.current.to_date, format: '%d %b'))
  end
  ## TODO: For mehdi
end
