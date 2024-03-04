require 'rails_helper'

RSpec.describe 'Product Navigator System ', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    Apartment::Tenant.switch(@current_company.subdomain.to_s) do
      seed_warehouse
      seed_products
      seed_warehouse_products
      seed_machine
    end
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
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

    fill_in 'product', with: 'component-b-1'
    find('#proprtion-1-4').click

    click_on 'Ajouter Matiere Premiere'

    Apartment::Tenant.switch(@current_company.subdomain) do
      @component_b_1_id = Association.last.id
    end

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

    accept_alert

    expect(page).to_not have_css("#component-#{@component_1_id}")
  end
end
