require 'rails_helper'
require 'capybara/rspec'

RSpec.describe 'Product Prices management', type: :system do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_warehouse
    seed_warehouse_products
    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to add a  sell price to a new product' do
    visit "/products/#{@product.id}"
    click_on "Ajouter un Prix d'achat et un prix de vente a cet article"

    click_button 'Définissez un nouveaux prix de vente'
    within find('#sell-price-modal') do
      fill_in 'price[amount]', with: '50'
      click_button 'Ajouter Prix'
    end
    expect(page).to have_text('50.0 TND')
  end

  it 'enables me to add a buy price to a new product ' do
    visit "/products/#{@product.id}"
    click_on "Ajouter un Prix d'achat et un prix de vente a cet article"
    click_button "Définissez un nouveaux prix d'achat"

    within find('#buy-price-modal') do
      fill_in 'price[amount]', with: '80'
      click_button 'Ajouter Prix'
    end
    expect(page).to have_text('80.0 (80.0) TND')
  end

  it 'enables me to edit a sell price to an old product' do
    visit "/products/#{@product.id}"
    click_on "Ajouter un Prix d'achat et un prix de vente a cet article"

    click_button 'Définissez un nouveaux prix de vente'
    within find('#sell-price-modal') do
      fill_in 'price[amount]', with: '50'
      click_button 'Ajouter Prix'
    end
    expect(page).to have_text('50.0 TND')

    click_on "Actualiser le prix d'achat et de vente"
    click_button 'Définissez un nouveaux prix de vente'
    within find('#sell-price-modal') do
      fill_in 'price[amount]', with: '60'
      click_button 'Ajouter Prix'
    end
    expect(page).to have_text('60.0 TND')
  end

  it 'enables me to edit a buy price to an old product' do
    visit "/products/#{@product.id}"
    click_on "Ajouter un Prix d'achat et un prix de vente a cet article"
    click_button "Définissez un nouveaux prix d'achat"

    within find('#buy-price-modal') do
      fill_in 'price[amount]', with: '80'
      click_button 'Ajouter Prix'
    end
    expect(page).to have_text('80.0 (80.0) TND')

    click_on "Actualiser le prix d'achat et de vente"
    click_button 'Définissez un nouveaux prix de vente'
    click_button "Définissez un nouveaux prix d'achat"
    within find('#buy-price-modal') do
      fill_in 'price[amount]', with: '100'
      click_button 'Ajouter Prix'
    end
    expect(page).to have_text('100.0 (100.0) TND')
  end
end
