require 'rails_helper'

RSpec.describe 'Inventory System Management', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_warehouse
    seed_products

    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'Can add and confirm an inventory with sync stock' do
    visit stock_warehouses_overview_path
    expect(page).to have_text(@warehouse.name)
    expect(page).to have_text(@warehouse.description)

    visit "/warehouses/#{@warehouse.id}"
    click_on 'library_books'

    # adding inventory
    inventory_number = find('#inventory_number').value
    click_on 'Ajouter un Article'
    find("select[name*='product_id']").select @product.name
    find("input[name*='quantity']").fill_in(with: 250)

    # adding inventory items
    click_on 'Ajouter un Article'
    all("select[name*='product_id']")[1].select @product_2.name
    all("input[name*='quantity']")[1].fill_in(with: 20)
    # Saving inventory draft
    click_button 'Créer un(e) Inventaire'

    visit "/warehouses/#{@warehouse.id}"
    click_on inventory_number

    expect(page).to have_text(@product.name)
    expect(page).to have_text('250')
    expect(page).to have_text(@product_2.name)
    expect(page).to have_text('20')

    # adding another inventory item
    click_on 'add'
    find("select[name*='product_id']").select @product_3.name
    find("input[name*='quantity']").fill_in(with: 500)
    click_on 'Créer un(e) Inventory item'

    expect(page).to have_text(@product.name)
    expect(page).to have_text('250')
    expect(page).to have_text(@product_2.name)
    expect(page).to have_text('20')
    expect(page).to have_text(@product_3.name)
    expect(page).to have_text('500')

    # deleting inventory item
    click_on('delete', match: :first)
    page.driver.browser.switch_to.alert.accept
    expect(page).to_not have_text(@product.name)
    expect(page).to_not have_text('3411')

    # Saving and synchro the quantity
    click_on('Confirmer et synchroniser le stock')
    page.driver.browser.switch_to.alert.accept
    expect(page).to have_text('0.0 %')

    visit "/warehouses/#{@warehouse.id}"
    expect(page).to have_text(@product_2.name)
    expect(page).to have_text('20')
    expect(page).to have_text(@product_3.name)
    expect(page).to have_text('500')
  end

  it 'Can add and confirm an inventory without sync stock' do
    visit stock_warehouses_overview_path
    expect(page).to have_text(@warehouse.name)
    expect(page).to have_text(@warehouse.description)

    visit "/warehouses/#{@warehouse.id}"

    click_on 'Entrée en stock'
    # fill_in 'product_name', with: @product.name
    select @product.name, from: 'transaction[product_id]'
    fill_in 'transaction[quantity]', with: '500'
    fill_in 'transaction[note]', with: 'inbound transaction test'
    click_button 'Entrée en stock'

    expect(page).to have_text('inbound transaction test')
    expect(page).to have_text('500')

    click_on 'library_books'

    inventory_number = find('#inventory_number').value
    click_on 'Ajouter un Article'
    find("select[name*='product_id']").select @product.name
    find("input[name*='quantity']").fill_in(with: 500)

    click_on 'Ajouter un Article'
    all("select[name*='product_id']")[1].select @product_2.name
    all("input[name*='quantity']")[1].fill_in(with: 895)

    click_button 'Créer un(e) Inventaire'
    visit "/warehouses/#{@warehouse.id}"
    click_on inventory_number

    expect(page).to have_text(@product.name)
    expect(page).to have_text('500')
    expect(page).to have_text(@product_2.name)
    expect(page).to have_text('895')
    click_on 'add'

    find("select[name*='product_id']").select @product_3.name
    find("input[name*='quantity']").fill_in(with: 968)
    click_on 'Créer un(e) Inventory item'

    expect(page).to have_text(@product.name)
    expect(page).to have_text('500')
    expect(page).to have_text(@product_2.name)
    expect(page).to have_text('895')
    expect(page).to have_text(@product_3.name)
    expect(page).to have_text('968')

    click_on('Confirmer Seulement')

    expect(page).to have_text('100.0 %')
    visit "/warehouses/#{@warehouse.id}"
    expect(page).to have_text(@product.name)
    expect(page).to have_text('500')
    expect(page).to_not have_text(@product_3.name)
    expect(page).to_not have_text(@product_2.name)
    expect(page).to_not have_text('895')
  end
end
