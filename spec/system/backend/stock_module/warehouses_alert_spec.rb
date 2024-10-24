require 'rails_helper'

RSpec.describe 'Warehouses alert', type: :system, js: true do
  include SpecHelpers
  before do
    setup_account_and_sign_in
    seed_warehouse
    seed_products
    seed_warehouse_products
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to check stock min alert' do
    visit stock_warehouses_overview_path

    # Add a product to the first warehouse
    find('i.material-icons', text: 'add_box', match: :first).click

    find('#product_select_id').select(@product.name)
    fill_in 'transaction[quantity]', with: '50'
    fill_in 'transaction[note]', with: 'inbound transaction test'

    click_button 'Entrée en stock'

    # Add a product to the seconde warehouse
    find('a.text-gray-800', text: @warehouse2.name).click

    find('i.material-icons', text: 'add_box', match: :first).click

    find('#product_select_id').select(@product.name)
    fill_in 'transaction[quantity]', with: '250'
    fill_in 'transaction[note]', with: 'inbound transaction test'

    click_button 'Entrée en stock'

    expect(page).to have_text(@product.name)
    expect(page).to have_text('50')
    expect(page).to have_text('250')

    expect(page).to have_css('span.bg-orange-500', count: 1)
    expect(page).to have_css('span.bg-gray-500', count: 1)
    expect(page).to have_css('span.bg-red-600.rounded-full', text: '1')
  end

  it 'enables me to check stock max alert' do
    visit stock_warehouses_overview_path

    # Add a product to the first warehouse
    find('i.material-icons', text: 'add_box', match: :first).click

    find('#product_select_id').select(@product.name)
    fill_in 'transaction[quantity]', with: '300'
    fill_in 'transaction[note]', with: 'inbound transaction test'

    click_button 'Entrée en stock'

    # Add a product to the seconde warehouse
    find('a.text-gray-800', text: @warehouse2.name).click

    find('i.material-icons', text: 'add_box', match: :first).click

    find('#product_select_id').select(@product.name)
    fill_in 'transaction[quantity]', with: '250'
    fill_in 'transaction[note]', with: 'inbound transaction test'

    click_button 'Entrée en stock'

    expect(page).to have_text(@product.name)
    expect(page).to have_text('300')
    expect(page).to have_text('250')

    expect(page).to have_css('span.bg-red-500', count: 1)
    expect(page).to have_css('span.bg-gray-500', count: 1)
    expect(page).to have_css('span.bg-red-600.rounded-full', text: '1')
  end
end
