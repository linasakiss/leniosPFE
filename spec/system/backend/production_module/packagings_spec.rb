require 'rails_helper'

RSpec.describe ' Product Packaging management ', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_product
    seed_packaging
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end
  it 'Add packaging without name & quantity' do
    visit "/products/#{@product.id}"
    click_on 'Ajouter Conditionnement'

    within '.actions' do
      click_on 'commit'
    end
    expect(page).to have_content('Nom doit être rempli(e)')
    expect(page).to have_content('Quantité doit être rempli(e)')
  end

  it 'Create packaging' do
    visit "/products/#{@product.id}"
    click_on 'Ajouter Conditionnement'

    fill_in 'packaging[name]', with: 'Pack1'
    fill_in 'packaging[quantity]', with: '30'

    within '.actions' do
      click_on 'commit'
    end
    expect(page).to have_content('Conditionnement a été ajoutée avec succés')
    expect(page).to have_content('Pack1')
  end

  it 'Create Properties packaging' do
    seed_packaging
    visit product_path(@packaging)

    click_button 'Ajouter Propriétés'
    find('#properties-key').set('nombre des pièces')
    fill_in 'packaging_properties_keyboard', with: '30'

    click_on 'commit'
    expect(page).to have_content('nombre des pièces')
    expect(page).to have_content('30')
  end

  it 'Edit packaging' do
    visit "/products/#{@product.id}"
    find('#list-packaging').click
    click_on 'edit'

    fill_in 'packaging[name]', with: 'Pack2'
    fill_in 'packaging[quantity]', with: '70'

    click_on 'commit'
    expect(page).to have_content('Pack2')
    expect(page).to have_content('70')
  end

  it 'Delete packaging' do
    visit "/products/#{@product.id}"
    find('#list-packaging').click
    accept_alert do
      click_on 'delete'
    end

    expect(page).to have_content('Conditionnement supprimée avec succés')
  end
end
