require 'rails_helper'

RSpec.describe 'Products management', type: :system do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_product
    seed_product_category
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to create products' do
    visit '/products'
    click_on 'add_circle_outline'

    fill_in 'product[name]', with: 'Mon Article'
    check 'product[is_component]'

    click_button 'Créer un(e) Article'

    expect(page).to have_text('Mon Article')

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

    click_button 'Modifier ce(tte) Article'

    expect(page).to have_text('Modified Article')
  end

  it 'enables me to delete products' do
    visit products_path
    click_link "delete_button_#{@product.id}"

    expect(page).to_not have_text(@product.name)
  end

  it 'enables me to see history products' do
    visit "/products/#{@product.id}"
    click_on 'edit'
    fill_in 'product[name]', with: 'Modified Article'
    check 'product[is_component]'
    click_button 'Modifier ce(tte) Article'

    visit products_path
    click_link "history_button_#{@product.id}"
    expect(page).to have_text('Modified Article')
    expect(page).to have_text(@user.email)
    @formatted_time = Time.zone.now.strftime('%d/%m/%Y %H:%M')
    expect(page).to have_text(@formatted_time)
  end
end
