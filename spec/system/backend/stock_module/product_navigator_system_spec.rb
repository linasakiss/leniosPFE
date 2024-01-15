require 'rails_helper'

RSpec.describe 'Product Navigator System ', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_warehouse
    seed_products
    seed_warehouse_products

    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to navigate between products' do
    visit '/articles/overview'
    click_on @product.name
    expect(page).to have_text(@product.name)
    expect(page).to have_text(formatted_number(@product.quantity))
    click_on @product_2.name
    expect(page).to have_text(@product_2.name)
    expect(page).to have_text(formatted_number(@product_2.quantity))
    click_on @product_3.name
    expect(page).to have_text(@product_3.name)
    expect(page).to have_text(formatted_number(@product_3.quantity))
  end

  it 'enables me to search a product' do
    visit '/articles/overview'
    fill_in id: 'icon_prefix',	with: @product.name
    expect(page).to have_text(@product.name, count: 1)
    expect(page).to_not have_text(@product_2.name)
    expect(page).to_not have_text(@product_3.name)
    click_on @product.name
    expect(page).to have_text(@product.name)
    find(id: 'tab-transactions').click
    expect(page).to have_text(formatted_number(@product.quantity))
    fill_in id: 'icon_prefix',	with: @product_2.name
    expect(page).to have_text(@product_2.name, count: 1)
    click_on @product_2.name
    expect(page).to have_text(@product_2.name)
    find(id: 'tab-transactions').click
    expect(page).to have_text(formatted_number(@product_2.quantity))
  end

  it 'enables me to add in/out transactions' do
    visit '/articles/overview'
    click_on @product.name

    find(id: 'tab-transactions').click
    click_on 'add_box'
    click_on @warehouse.name.to_s

    within '#modal-transaction' do
      fill_in 'transaction[quantity]', with: '150'
      fill_in 'transaction[date]', with: Time.zone.today.strftime('%Y-%m-%d')
      click_button 'Entrée en stock'
    end
    expect(page).to have_text('le Mouvement de stock a été crée avec succès')

    expect(page).to have_text(@product.name)
    find(id: 'tab-transactions').click
    expect(page).to have_text(formatted_number(@product.quantity))
    expect(page).to have_text(@warehouse.name)

    click_on 'indeterminate_check_box'
    within "#out-product-#{@product.id}" do
      click_on @warehouse.name.to_s
    end
    within '#modal-transaction' do
      fill_in 'transaction[quantity]', with: '120'
      fill_in 'transaction[date]', with: Time.zone.today.strftime('%Y-%m-%d')
      click_button 'Sortie de stock'
    end
    expect(page).to have_text('le Mouvement de stock a été crée avec succès')
    expect(page).to have_text(@product.name)
    find(id: 'tab-transactions').click
    expect(page).to have_text(formatted_number(@product.quantity))
    expect(page).to have_text(30)
    expect(page).to have_text(@warehouse.name)
  end

  it 'enables me to add/edit/remove product charactertistics' do
    visit '/articles/overview'
    click_on @product.name
    find('#add-characteristic-btn').click
    fill_in 'property', with: 'Property1'
    fill_in 'product[custom_fields][keyboard]', with: 'random_value'

    button = find('#add-characteristic-btn', visible: false)
    execute_script('arguments[0].scrollIntoView(true)', button)
    click_button "Ajouter une Caractéristique de l'article", visible: false
    expect(page).to have_text('Property1')
    expect(page).to have_text('random_value')

    find('.edit-chracteristic', visible: false).click
    fill_in 'product[custom_fields][Property1]', with: 'Edited_Property'
    click_on 'ok'
    expect(page).to have_text('Edited_Property')

    click_on 'delete'
    page.driver.browser.switch_to.alert.accept

    expect(page).to_not have_text('Edited_Property')
    expect(page).to_not have_text('Property1')
  end

  it 'enables me to add components' do
    visit '/articles/overview'
    click_on @product.name

    click_on 'Nomenclature'
    find('#product-structure-trigger').click
    click_on 'Créer une nouvelle nomenclature'
    fill_in 'bom[name]', with: 'Bom 1'
    fill_in 'bom[reference]', with: 'MD95'
    click_on 'commit'
    within "##{dom_id(@product)}" do
      find('.add-component').click
    end

    fill_in 'product', with: 'component-a-1'

    actions_element = find('.actions')
    scroll_to(actions_element)

    find(id: 'proprtion-1-2').click

    click_on 'Ajouter Matiere Premiere'
    expect(page).to have_text('component-a-1')

    expect(page).to have_text('0.5')

    Apartment::Tenant.switch(@current_company.subdomain) do
      @component_1_id = Association.last.id
    end

    within "#component-#{@component_1_id}" do
      find('.add-component').click
    end
    click_on 'Nouvelle Nomenclature'
    fill_in 'bom[name]', with: 'component-a-1 B 1'
    fill_in 'bom[reference]', with: 'CA11B'
    find('#submit_bom').click
    fill_in 'product', with: 'component-b-1'
    find('#proprtion-1-4').click

    click_on 'Ajouter Matiere Premiere'

    Apartment::Tenant.switch(@current_company.subdomain) do
      @component_b_1_id = Association.last.id
    end
    component = find("#component-#{@component_b_1_id}")

    scroll_to(component, align: :top)

    expect(page).to have_text('component-b-1')
    expect(page).to have_text('0.25')

    within "##{dom_id(@product)}" do
      find('.add-component').click
    end

    fill_in 'product', with: 'component-a-2'
    fill_in 'association[proportion]', with: 2

    click_on 'Ajouter Matiere Premiere'

    expect(page).to have_text('component-a-2')
    expect(page).to have_text('2')

    within "#component-#{@component_1_id}" do
      click_on 'delete'
    end

    page.driver.browser.switch_to.alert.accept

    expect(page).to_not have_css("#component-#{@component_1_id}")
  end

  it 'enables me to add a product picture' do
    visit '/articles/overview'
    click_on @product.name
    find(:xpath, '//*[@name="product[picture]"]', visible: false, match: :first).set(Rails.root.join('spec', 'fixtures', 'images', 'mehdi.jpg').to_s)
    expect(page).to have_text("L'image de l'article a été actualisée avec succés")
  end
end
