require 'rails_helper'
RSpec.describe 'Products management', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    Apartment::Tenant.switch!(@current_company.subdomain)

    seed_product
    seed_bom(product: @product)
    @component = create(:raw_material)
    @component1 = create(:raw_material)
    @association = seed_association(bom: @bom, component_id: @component.id, final_product_id: @product.id)
    @association1 = seed_association(bom: @bom, component_id: @component1.id, final_product_id: @product.id)

    seed_product_category
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to create products' do
    visit '/products'
    click_on 'add_circle_outline'
    fill_in 'product[name]', with: 'Mon Article'

    click_button 'Créer un(e) Article'

    expect(page).to have_text('Mon Article')

    visit '/products'
    click_on 'add_circle_outline'
    fill_in 'product[name]', with: 'Mon Article2'

    click_button 'Créer un(e) Article'

    expect(page).to have_text('Mon Article2')
  end

  it 'enables me to edit products' do
    visit "/products/#{@product.id}"
    click_on 'edit'
    fill_in 'product[name]', with: 'Modified Article'
    fill_in 'product[weight]', with: '0.75'

    click_button 'Modifier ce(tte) Article'

    expect(page).to have_text('Modified Article')
  end

  it 'enables me to delete products' do
    Bullet.enable = false
    visit products_path
    click_link "delete_button_#{@product.id}"
    accept_alert
    expect(page).to_not have_text(@product.name)
    Bullet.enable = true
    Bullet.unused_eager_loading_enable = false
  end

  it 'enables me to see history products' do
    visit "/products/#{@product.id}"
    click_on 'edit'
    fill_in 'product[name]', with: 'Modified Article'
    click_button 'Modifier ce(tte) Article'

    visit products_path
    click_link "history_button_#{@product.id}"

    expect(page).to have_text('Modified Article')
    expect(page).to have_text(@user.email)
    @formatted_time = Time.zone.now.strftime('%d/%m/%Y %H:%M')
    expect(page).to have_text(@formatted_time)
  end

  it 'enables me to view deleted associations' do
    Apartment::Tenant.switch!(@current_company.subdomain)
    visit "/products/#{@product.id}"

    click_on 'Process'
    find('#product-structure-trigger').click

    find('.add-component').click
    fill_in 'product', with: 'component-a-1'
    fill_in 'association[proportion]', with: '0.5'

    click_button 'commit'
    wait_for_ajax
    sleep(0.5)

    Apartment::Tenant.switch! @current_company.subdomain
    component = Product.find_by(name: 'component-a-1')
    current_association = Association.find_by(bom_id: @product.default_bom.id, component_id: component.id, final_product_id: @product.id, proportion: 0.5)

    find("#association-dropdown-#{current_association.id}").hover
    find("#delete-association-#{current_association.id}").click
    accept_alert

    click_on 'more_vert'
    click_on 'Matières premières Supprimées'
    expect(page).to have_text(@product.name)

    click_on 'history'

    expect(page).to have_text('Supprimé')
    expect(page).to have_text(@association.variable_consumption)
    expect(page).to have_text(@association.final_product_id)
    expect(page).to have_text(@association.component_id)
    expect(page).to have_text(@association.unit)
  end
end
