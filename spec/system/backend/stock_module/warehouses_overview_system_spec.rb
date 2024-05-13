require 'rails_helper'

RSpec.describe 'Warehouses Overview (Stock management)', type: :system do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_warehouse
    seed_warehouse_products
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to display warehouses and add transactions', js: true do
    visit stock_warehouses_overview_path

    expect(page).to have_text(@warehouse.name)
    expect(page).to have_text(@warehouse.description)

    within "##{dom_id(@warehouse)}" do
      click_on 'add_box'
    end

    # fill_in 'product_name', with: @product.name
    find('#product_select_id').select(@product.name)
    fill_in 'transaction[quantity]', with: '9'
    fill_in 'transaction[note]', with: 'inbound transaction test 2'
    click_button 'Entrée en stock'

    expect(page).to have_text(@product.name)
    expect(page).to have_text('9')
  end

  it 'enables me to add a delivery note' do
    visit stock_warehouses_overview_path

    within "##{dom_id(@warehouse)}" do
      click_on 'local_shipping'
    end

    expect(page).to have_text('Ajouter un bon de livraison')
  end
end
