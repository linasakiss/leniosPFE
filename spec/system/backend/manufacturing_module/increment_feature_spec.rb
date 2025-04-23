require 'rails_helper'

RSpec.describe 'increment feature', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in

    @company = seed_company
    seed_product
    seed_machine
    seed_packaging(product: @product)
    @last_production1 = seed_production(user_id: @user.id, quantity_type: 'Packaging', packaging_quantity: 2.0, machine: @machine, product: @product, quantity: 1000, duration: 2.0)
    @last_production2 = seed_production(user_id: @user.id, quantity_type: 'Piece', packaging_quantity: 10, machine: @machine, product: @product, quantity: 5000, duration: 4.0)
    @workorder = seed_workorder(product_id: @product.id, machine: @machine, status: 1)
    seed_production_user

    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'Start production with Packaging' do
    visit operator_view_path(@machine)

    click_on 'Incrémenter Production'

    find('#quantity_type_select').find("option[value='Packaging']").select_option

    packaging_select = find('#packaging_select', visible: true)
    expect(packaging_select).to have_selector('option', minimum: 1)

    selected_option = packaging_select.all('option').size == 1 ? packaging_select.all('option').first : packaging_select.all('option')[1]
    selected_option.select_option

    find('#user_select').select

    click_button 'Lancer la production'

    find('input[type="submit"][value="+"]').click
    expect(page).to have_content('1')
    find('input[type="submit"][value="+"]').click
    expect(page).to have_content('2')
    find('input[type="submit"][value="+"]').click
    sleep(2)
    expect(page).to have_content('3')

    click_link '-'
    expect(page).to have_content('2')

    click_on 'check'

    expect(@last_production1.packaging_quantity).to eq(2.0)
    expect(@last_production1.quantity).to eq(1000)
    expect(@last_production1.duration).to eq(2.0)
    expect(@last_production1.quantity_type).to eq('Packaging')
    expect(@last_production1.user_id).to eq(@user.id)
  end

  it 'Start production with Piece' do
    visit operator_view_path(@machine)

    click_on 'Incrémenter Production'

    find('#quantity_type_select').find("option[value='Piece']").select_option

    find('#user_select').select

    click_button 'Lancer la production'

    find('input[type="submit"][value="+"]').click
    expect(page).to have_content('1')
    find('input[type="submit"][value="+"]').click
    expect(page).to have_content('2')

    click_link '-'
    expect(page).to have_content('1')

    click_on 'check'

    expect(@last_production2.packaging_quantity).to eq(10)
    expect(@last_production2.quantity).to eq(5000)
    expect(@last_production2.duration).to eq(4.0)
    expect(@last_production2.quantity_type).to eq('Piece')
    expect(@last_production2.user_id).to eq(@user.id)
  end

  it 'Edit production' do
    visit operator_view_path(@machine)

    click_on 'Incrémenter Production'

    find('#quantity_type_select').find("option[value='Piece']").select_option

    find('#user_select').select

    click_button 'Lancer la production'

    click_on 'edit'

    fill_in 'production[quantity]', with: '20'
    fill_in 'production[packaging_quantity]', with: '10'
    fill_in 'production[total_weight]', with: '100'
    fill_in 'production[unit_weight]', with: '0.001'
    fill_in 'labor_time_hours', with: '8'
    fill_in 'labor_time_minutes', with: '30'

    click_on 'Modifier ce(tte) Production'

    Apartment::Tenant.switch! @current_company.subdomain
    @last_production = Production.last

    expect(page).to have_content('La production a été mise à jour avec succès')
    expect(page).to have_content('20')
    expect(@last_production.labor_time).to eq(8.5)
    expect(@last_production.quantity_type).to eq('Piece')
    expect(@last_production.user_id).to eq(3)
  end
end
