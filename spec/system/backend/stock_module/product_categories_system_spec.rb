require 'rails_helper'

RSpec.describe 'Product Categories management', type: :system do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_product_category
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to create product categories' do
    visit '/product_categories'
    click_on "Ajouter une Catégorie d'Article"

    fill_in 'product_category[name]', with: 'Categorie1'

    click_button "Créer un(e) Catégorie d'article"

    expect(page).to have_text('Categorie1')
  end

  it 'enables me to edit product category' do
    visit '/product_categories'

    click_on 'edit'

    fill_in 'product_category[name]', with: 'Modified Category'

    click_button "Modifier ce(tte) Catégorie d'article"

    expect(page).to have_text('Modified Category')
  end

  it 'enables me to delete product category', js: true do
    visit product_categories_path
    click_on 'delete'
    accept_alert

    expect(page).to_not have_text(@product_category.name)
  end

  it 'narrows results by a product category search', js: true do
    visit product_categories_path

    fill_in :search, with: @product_category.name

    page.execute_script("$('#search-form').submit()")

    expect(page).to have_text(@product_category.name)
  end
end
