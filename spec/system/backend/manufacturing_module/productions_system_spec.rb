require 'rails_helper'

RSpec.describe 'Productions management', type: :system do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_operation_machines
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to edit productions' do
    seed_production(product: @operation_machine.operation.product, machine: @operation_machine.machine, defective_quantity: 100)

    visit production_path(@production)

    expect(page).to have_text(@production.product.name)
    expect(page).to have_text(formatted_number(@production.quantity))
    expect(page).to have_text(@production.machine.name)

    click_on 'edit'

    fill_in 'production[quantity]', with: 1500
    fill_in 'duration_hours', with: 2
    fill_in 'duration_minutes', with: 30
    select @operation_machine.operation.product.name, from: 'production_product_id'

    click_on id: 'submit-production'

    expect(page).to have_text(@operation_machine.operation.product.name)
    expect(page).to have_text('1 500')
    expect(page).to have_text('2 h 30 m')
    expect(page).to have_text('2 h 30 m')
    expect(page).to have_text('93.75 %') # Quality Rate
    expect(page).to have_text('64.0 %') # Performance Rate
  end

  it 'enables me to view deleted productions' do
    seed_production(product: @operation_machine.operation.product, machine: @operation_machine.machine, defective_quantity: 100, quantity: 50, user_weight: 10)

    visit production_path(@production)

    click_on 'delete'

    visit '/productions/deleted_productions'

    expect(page).to have_text(@operation_machine.operation.product.name)
    expect(page).to have_text('destroy')

    click_on 'history'
    expect(page).to have_text(@production.defective_quantity)
    expect(page).to have_text(@production.quantity)
    expect(page).to have_text(@production.user_weight)
    expect(page).to have_text(@operation_machine.machine.id)
    expect(page).to have_text('Supprimé')
  end

  it 'enables me to view add product from production form' do
    visit new_production_path

    click_on 'add_product'

    fill_in 'product[name]', with: 'prod1'

    click_on 'OK'

    visit '/products'

    expect(page).to have_text('prod1')
  end
end
RSpec.describe 'add operation', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to add operation from production form' do
    seed_product(is_final_product: true)
    seed_bom(product: @product)
    visit new_production_path

    select @product.name, from: 'production[product_id]'

    click_on 'add_operation'

    fill_in 'operation[name]', with: 'operation1'

    click_on 'OK'
    sleep 0.5
    Apartment::Tenant.switch! @current_company.subdomain
    expect(Operation.last.name).to eq('operation1')
  end

  it 'enables me to add operation from production form' do
    Apartment::Tenant.switch! @current_company.subdomain
    seed_products
    seed_machine

    visit products_navigator_path(@product)
    # Adding operation machine
    find('#product-structure-trigger').click

    within "##{dom_id(@product)}" do
      click_on '+ Opération'
      click_on 'Production'
    end

    fill_in 'operation[name]', with: 'operation 1'
    find('#add-to-operations-machines').click
    select @machine.name, from: 'operation_machine_id'
    fill_in 'batch_size', with: '1000'
    fill_in 'batch_duration', with: '1'
    fill_in 'setup_time', with: '0.3'

    click_on 'Créer un(e) Operation'
    sleep 1
    Apartment::Tenant.switch! @current_company.subdomain
    current_operation = Operation.first
    find("##{'operation 1'.parameterize}").click

    expect(page).to have_text('operation 1')
    expect(page).to have_text(@machine.name)
    expect(page).to have_text('1 000 / h')
    expect(page).to have_text('0h 18m')
    # Adding 1st operation association
    find("#operation-dropdown-#{current_operation.id}").hover
    find("#add-operation-product-#{current_operation.id}").click
    find('#product_name').click
    fill_in 'product_name', with: @product_2.name[0, 2]
    find('.autocomplete-content').click

    within '.actions' do
      click_button 'commit'
    end

    sleep 2

    # Adding 2nd operation association
    find("#operation-dropdown-#{current_operation.id}").hover
    find("#add-operation-product-#{current_operation.id}").click
    find('#product_name').click
    fill_in 'product_name', with: @product_3.name[0, 2]
    find('.autocomplete-content').click

    within '.actions' do
      click_button 'commit'
    end

    sleep 1
    seed_workorder(product: @product, machine: @machine, quantity: 2000, status: 1)
    sleep 2
    sign_in @user
    visit production_board_path
    within find('.machines') do
      find('#stop-suspend-production').click
      find('#add-suspend-production').click
    end

    fill_in 'duration_hours', with: 2
    fill_in 'production[quantity]', with: 150
    fill_in 'production_sub_productions_attributes_0_quantity', with: 30
    fill_in 'production_sub_productions_attributes_1_quantity', with: 120
    click_on id: 'submit-production'
    sleep 2
    visit 'productions/1'

    Apartment::Tenant.switch!(@current_company.subdomain.to_s)
    sign_in @user
    expect(@product.operations.first.operation_associations.count).to eq(2)
    expect(page).to have_text(@product_2.name)
    expect(page).to have_text(@product_3.name)
    expect(page).to have_text(@product.name)
    expect(page).to have_text('150')
    expect(page).to have_text('2 h 0 m')
    @last_production = Production.last
    expect(@last_production.sub_productions.first.quantity).to eq(30)
    expect(@last_production.sub_productions.last.quantity).to eq(120)
  end
end
