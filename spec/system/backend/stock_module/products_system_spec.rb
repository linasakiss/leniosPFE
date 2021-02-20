require 'rails_helper'

RSpec.describe 'Products management', type: :system do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_product
    seed_product_category
    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to create products' do
    visit '/products'
    click_on 'add_circle_outline'

    fill_in 'product[name]', with: 'Mon Article'
    check 'product[is_component]'

    fill_in 'product_category', with: @product_category.name

    click_button 'Créer un(e) Article'

    expect(page).to have_text('Mon Article')
    expect(page).to have_text(@product_category.name)

    visit '/products'

    click_on 'add_circle_outline'

    fill_in 'product[name]', with: 'Mon Article2'
    check 'product[is_final_product]'

    click_button 'Créer un(e) Article'

    expect(page).to have_text('Mon Article2')
  end

  it 'enables me to edit products' do
    visit "/products/#{@product.id}"
    click_on 'edit'
    fill_in 'product[name]', with: 'Modified Article'
    check 'product[is_component]'
    fill_in 'product_category', with: 'Modified Category'

    click_button 'Modifier ce(tte) Article'

    expect(page).to have_text('Modified Article')
    expect(page).to have_text('Modified Category')
  end

  it 'enables me to delete products' do
    visit products_path
    click_on 'delete'

    expect(page).to_not have_text(@product.name)
  end
end
