require 'rails_helper'

RSpec.describe 'Warehouse Transactions management', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_warehouse
    seed_warehouse_products
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to create in/out transactions within a warehouse with correct warehouse product count' do
    visit "/warehouses/#{@warehouse.id}"

    # first Inbound Transaction

    click_on 'Entrée en stock'
    # fill_in 'product_name', with: @product.name
    find('#product_select_id').select(@product.name)
    fill_in 'transaction[quantity]', with: '121'
    fill_in 'transaction[note]', with: 'inbound transaction test'
    click_button 'Entrée en stock'
    unless page.has_selector?('nav .user-profile', visible: true)
      sign_in @user
    end
    Apartment::Tenant.switch(@current_company.subdomain) do
      visit warehouses_path
      click_link @warehouse.name
    end

    expect(page).to have_text('inbound transaction test')
    within '#last-transactions' do
      expect(page).to have_text('121', count: 2) # transaction quantity + remaining quantity
    end
    # Second Inbound Transaction

    click_on 'Entrée en stock'
    # fill_in 'product_name', with: @product.name
    find('#product_select_id').select(@product.name)
    fill_in 'transaction[quantity]', with: '9'
    fill_in 'transaction[note]', with: 'inbound transaction test 2'
    click_button 'Entrée en stock'
    unless page.has_selector?('nav .user-profile', visible: true)
      sign_in @user
    end
    Apartment::Tenant.switch(@current_company.subdomain) do
      visit warehouses_path
      click_link @warehouse.name
    end

    expect(page).to have_text('inbound transaction test 2')

    within '#warehouses-products' do
      expect(page).to have_text('130') # Product quantity
    end

    within '#last-transactions' do
      expect(page).to have_text('9') # Transaction quantity
      expect(page).to have_text('121') # First Remaining quantity
      expect(page).to have_text('130') # Second Remaining quantity
    end

    # first Outbound Transaction

    click_on 'Sortie de stock'
    # fill_in 'product_name', with: @product.name
    find('#product_select_id').select(@product.name)
    fill_in 'transaction[quantity]', with: '30'
    fill_in 'transaction[note]', with: 'outbound transaction test'
    click_button 'Sortie de stock'
    unless page.has_selector?('nav .user-profile', visible: true)
      sign_in @user
    end
    Apartment::Tenant.switch(@current_company.subdomain) do
      visit warehouses_path
      click_link @warehouse.name
    end

    expect(page).to have_text('outbound transaction test')

    within '#warehouses-products' do
      expect(page).to have_text('100') # Product quantity
    end

    within '#last-transactions' do
      expect(page).to have_text('30') # Transaction quantity
      expect(page).to have_text('121') # First Remaining quantity
      expect(page).to have_text('130') # Second Remaining quantity
      expect(page).to have_text('100') # Third Remaining quantity
    end

    # Second Outbound Transaction

    click_on 'Sortie de stock'
    # fill_in 'product_name', with: @product.name
    find('#product_select_id').select(@product.name)
    fill_in 'transaction[quantity]', with: '22'
    fill_in 'transaction[note]', with: 'outbound transaction test 2'
    click_button 'Sortie de stock'
    unless page.has_selector?('nav .user-profile', visible: true)
      sign_in @user
    end
    Apartment::Tenant.switch(@current_company.subdomain) do
      visit warehouses_path
      click_link @warehouse.name
    end

    expect(page).to have_text('outbound transaction test 2')
    within '#warehouses-products' do
      expect(page).to have_text('78') # Product quantity
    end

    within '#last-transactions' do
      expect(page).to have_text('22') # Transaction quantity
      expect(page).to have_text('121') # First Remaining quantity
      expect(page).to have_text('130') # Second Remaining quantity
      expect(page).to have_text('100') # Third Remaining quantity
      expect(page).to have_text('78') # Fourth Remaining quantity
    end

    # Modify one old inbound transaction quantity
    visit edit_warehouse_transaction_path(warehouse_id: 1, id: 1)
    find('#product_select_id').select(@product.name)
    fill_in 'transaction[quantity]', with: '150'
    click_button 'Confirmer'
    visit "/warehouses/#{@warehouse.id}"

    within '#warehouses-products' do
      expect(page).to have_text('107') # Product quantity
    end

    within '#last-transactions' do
      expect(page).to have_text('150', count: 2) # First Remaining quantity + transaction quantity
      expect(page).to have_text('159') # Second Remaining quantity
      expect(page).to have_text('129') # Third Remaining quantity
      expect(page).to have_text('107') # Fourth Remaining quantity
    end

    # Modify one old outbound transaction quantity
    visit edit_warehouse_transaction_path(warehouse_id: 1, id: 3)
    find('#product_select_id').select(@product.name)
    fill_in 'transaction[quantity]', with: '40'
    click_button 'Confirmer'
    unless page.has_selector?('nav .user-profile', visible: true)
      sign_in @user
    end
    Apartment::Tenant.switch(@current_company.subdomain) do
      visit warehouses_path
      click_link @warehouse.name
    end

    within '#warehouses-products' do
      expect(page).to have_text('97') # Product quantity
    end

    within '#last-transactions' do
      expect(page).to have_text('40') # Transaction quantity
      expect(page).to have_text('150', count: 2) # First Remaining quantity + transaction quantity
      expect(page).to have_text('159') # Second Remaining quantity
      expect(page).to have_text('119') # Third Remaining quantity
      expect(page).to have_text('97') # Fourth Remaining quantity
    end
  end

  it 'enables me to see history transaction' do
    visit "/warehouses/#{@warehouse.id}"
    click_on 'Entrée en stock'
    find('#product_select_id').select(@product.name)
    fill_in 'transaction[quantity]', with: '121'
    fill_in 'transaction[note]', with: 'inbound transaction test'
    click_button 'Entrée en stock'
    unless page.has_selector?('nav .user-profile', visible: true)
      sign_in @user
    end
    Apartment::Tenant.switch(@current_company.subdomain) do
      visit warehouses_path
      click_link @warehouse.name
    end

    expect(page).to have_text('inbound transaction test')
    within '#last-transactions' do
      expect(page).to have_text('121', count: 2)
    end

    visit edit_warehouse_transaction_path(warehouse_id: 1, id: 1)
    find('#product_select_id').select(@product.name)
    fill_in 'transaction[quantity]', with: '150'
    fill_in 'transaction[note]', with: 'outbound transaction test'
    click_button 'Confirmer'
    visit "/warehouses/#{@warehouse.id}"
    all('.dropdown-trigger').last.click
    find('ul.dropdown-content li', text: 'history', visible: true).click
    expect(page).to have_text('121')
    expect(page).to have_text('150')
    expect(page).to have_text(@product.name)
    expect(page).to have_text(@user.email)
    expect(page).to have_text('inbound transaction test')
    expect(page).to have_text('transaction test')
  end

  it 'enables me to see Deleted transaction' do
    sign_in @user
    Apartment::Tenant.switch!(@current_company.subdomain)
    visit "/warehouses/#{@warehouse.id}"

    click_on 'Entrée en stock'
    find('#product_select_id').select(@product.name)
    fill_in 'transaction[quantity]', with: '121'
    fill_in 'transaction[note]', with: 'inbound transaction test'
    click_button 'Entrée en stock'
    unless page.has_selector?('nav .user-profile', visible: true)
      sign_in @user
    end
    Apartment::Tenant.switch(@current_company.subdomain) do
      visit warehouses_path
      click_link @warehouse.name
    end

    expect(page).to have_text('inbound transaction test')
    within '#last-transactions' do
      expect(page).to have_text('121', count: 2)
    end

    accept_alert do
      all('.dropdown-trigger').last.click
      find('ul.dropdown-content li', text: 'delete', visible: true).click
    end

    click_link 'Transactions supprimées'

    click_link 'Voir Historique'

    expect(page).to have_text('121')
    expect(page).to have_text(@product.name)
    expect(page).to have_text('inbound transaction test')
  end

  it 'enables me to delete safely a product_warehouse' do
    visit "/warehouses/#{@warehouse.id}"

    click_on 'Entrée en stock'
    # fill_in 'product_name', with: @product.name
    find('#product_select_id').select(@product.name)
    fill_in 'transaction[quantity]', with: '121'
    fill_in 'transaction[note]', with: 'inbound transaction test'
    click_button 'Entrée en stock'
    unless page.has_selector?('nav .user-profile', visible: true)
      sign_in @user
    end
    Apartment::Tenant.switch(@current_company.subdomain) do
      within "#warehouses_product_#{WarehousesProduct.last.id}" do
        click_on 'delete'
        page.driver.browser.switch_to.alert.accept
      end

      # product_warehouse was deleted from
      expect('#warehouses-products').to_not have_text(@product.name)

      # OUT transaction was created

      expect(page).to have_text("l'article a été supprimé de cet entrepôt avec succes")
    end
  end
end
