require 'rails_helper'

RSpec.describe 'Products management', type: :system do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_product
    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to create products' do
    visit '/products'
    click_on 'add_circle_outline'

    fill_in 'product[name]', with: 'Mon Article'
    fill_in 'product[quantity]', with: '50'
    fill_in 'product[tag_name]', with: 'Libelle'
    check 'product[is_component]'

    click_button 'Créer un(e) Article'

    expect(page).to have_text('Mon Article')
    expect(page).to have_text('50.0')

    click_on 'retour'

    click_on 'add_circle_outline'

    fill_in 'product[name]', with: 'Mon Article2'
    fill_in 'product[quantity]', with: '90'
    fill_in 'product[tag_name]', with: 'Libelle2'
    check 'product[is_final_product]'

    click_button 'Créer un(e) Article'

    expect(page).to have_text('Mon Article2')
    expect(page).to have_text('90.0')
  end

  it 'enables me to edit products' do
    visit "/products/#{@product.id}"
    click_on 'edit'
    fill_in 'product[name]', with: 'Modified Article'
    fill_in 'product[quantity]', with: '150'
    fill_in 'product[tag_name]', with: 'Libelle3'
    check 'product[is_component]'

    click_button 'Modifier ce(tte) Article'

    expect(page).to have_text('Modified Article')
    expect(page).to have_text('150.0')
    expect(page).to have_text('Cet article est utilise comme Matiere premiere')
  end

  it 'enables me to delete products' do
    visit "/products/#{@product.id}"
    click_on 'delete'

    expect(page).to_not have_text(@product.name)
  end
end
