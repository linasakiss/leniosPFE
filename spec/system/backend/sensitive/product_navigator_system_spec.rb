require 'rails_helper'

RSpec.describe 'Product Navigator System ', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    Apartment::Tenant.switch!(@current_company.subdomain.to_s)
    seed_warehouse
    seed_products
    seed_warehouse_products
    seed_machine
    seed_quality_defect
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to navigate between products' do
    visit '/articles/overview'
    click_on @product.name
    expect(page).to have_text(@product.name)
    expect(page).to have_text(formatted_number(@product.quantity))
    click_on @product_2.name
    expect(page).to have_text(@product_2.name)
    expect(page).to have_text(formatted_number(@product_2.quantity))
    click_on @product_3.name
    expect(page).to have_text(@product_3.name)
    expect(page).to have_text(formatted_number(@product_3.quantity))
  end

  it 'enables me to search a product' do
    visit '/articles/overview'
    fill_in id: 'search_input',	with: @product.name
    expect(page).to have_text(@product.name, count: 1)
    expect(page).to_not have_text(@product_2.name)
    expect(page).to_not have_text(@product_3.name)
    click_on @product.name
    expect(page).to have_text(@product.name)
    find(id: 'tab-transactions').click
    expect(page).to have_text(formatted_number(@product.quantity))
    fill_in id: 'search_input',	with: @product_2.name
    expect(page).to have_text(@product_2.name, count: 1)
    click_on @product_2.name
    expect(page).to have_text(@product_2.name)
    find(id: 'tab-transactions').click
    expect(page).to have_text(formatted_number(@product_2.quantity))
  end

  it 'enables me to add in/out transactions' do
    visit overview_products_navigator_index_path
    sign_in @user
    click_on @product.name

    find(id: 'tab-transactions').click
    click_on 'add_box'
    click_on @warehouse.name.to_s

    fill_in 'transaction[quantity]', with: '150'
    fill_in 'transaction[date]', with: Time.zone.today.strftime('%Y-%m-%d')
    click_button 'Entrée en stock'

    expect(page).to have_text(@product.name)
    visit overview_products_navigator_index_path
    sleep(2)
    click_on @product.name
    sleep(2)
    find(id: 'tab-transactions').click
    expect(page).to have_text(formatted_number(@product.quantity))
    expect(page).to have_text(@warehouse.name)

    click_on 'indeterminate_check_box'
    within "#out-product-#{@product.id}" do
      click_on @warehouse.name.to_s
    end

    fill_in 'transaction[quantity]', with: '120'
    fill_in 'transaction[date]', with: Time.zone.today.strftime('%Y-%m-%d')
    click_button 'Sortie de stock'

    expect(page).to have_text(@product.name)
    visit overview_products_navigator_index_path
    sleep(2)
    click_on @product.name
    sleep(2)
    find(id: 'tab-transactions').click
    expect(page).to have_text(formatted_number(@product.quantity))
    expect(page).to have_text(30)
    expect(page).to have_text(@warehouse.name)
  end

  it 'enables me to add/edit/remove product charactertistics' do
    visit '/articles/overview'
    click_on @product.name
    find('#add-characteristic-btn').click
    fill_in 'property', with: 'Property1'
    fill_in 'product[custom_fields][keyboard]', with: 'random_value'

    button = find('#add-characteristic-btn', visible: false)
    execute_script('arguments[0].scrollIntoView(true)', button)
    click_button "Ajouter une Caractéristique de l'article", visible: false
    expect(page).to have_text('Property1')
    expect(page).to have_text('random_value')

    find('.edit-chracteristic', visible: false).click
    fill_in 'product[custom_fields][Property1]', with: 'Edited_Property'
    click_on 'ok'
    expect(page).to have_text('Edited_Property')

    within('#characteristic-panel') do
      accept_confirm do
        first('a', text: 'delete', exact_text: true).click
      end
    end

    expect(page).to_not have_text('Edited_Property')
    expect(page).to_not have_text('Property1')
  end

  it 'enables me to add a product picture' do
    visit '/articles/overview'
    click_on @product.name
    find(:xpath, '//*[@name="product[picture]"]', visible: false, match: :first).set(Rails.root.join('spec', 'fixtures', 'images', 'mehdi.jpg').to_s)
    expect(page).to have_text("L'image de l'article a été actualisée avec succés")
  end

  it 'enables me create BoM, Operations (machine and quality) and Associations' do
    visit products_navigator_path(@product)

    # adding operation machine

    find('#product-structure-trigger').click

    find('#new_bom').click
    fill_in 'bom[name]', with: 'Bom 1'
    click_button 'commit'

    within "##{dom_id(@product)}" do
      click_on '+ Opération'
      click_on 'Production'
    end

    fill_in 'operation[name]', with: 'operation 1'
    find('#add-to-operations-machines').click
    find('#operation_machine_id').select @machine.name
    find('#batch_size').fill_in(with: '1000')
    find('#batch_duration').fill_in(with: '1')
    find('#setup_time').fill_in(with: '0.3')

    click_on 'Créer un(e) Operation'
    find('#product-structure-trigger').click
    expect(page).to have_text('operation 1')

    Apartment::Tenant.switch! @current_company.subdomain
    current_operation = Operation.first

    find("##{'operation 1'.parameterize}").click

    expect(page).to have_text(@machine.name)
    expect(page).to have_text('1 000 / h')
    expect(page).to have_text('0h 18m')

    # adding product + component
    collapsible = find('.collapsible-header')
    scroll_to(collapsible)

    within "##{dom_id(@product)}" do
      find('.add-component').click
    end

    fill_in 'product', with: 'component-a-1'
    find('#association-wastes').click
    find('label[for="association_wastable"]').click

    find('#proprtion-1-2').click

    actions_element = find('.actions')
    scroll_to(actions_element)

    click_on 'Ajouter Matiere Premiere'

    5.times { find('body').send_keys(:page_down) }

    expect(page).to have_text('component-a-1')
    expect(page).to have_text('0.5')

    # adding operation quality control
    within "##{dom_id(@product)}" do
      find("#product-operation-dropdown-#{@product.id}").hover
      find("#product-new-operation-quality-control-#{@product.id}").click
    end

    fill_in 'operation[name]', with: 'operation_1'
    select @quality_defect.name, from: 'operation[operation_quality_controls_attributes][0][quality_defect_id]'
    fill_in 'operation[operation_quality_controls_attributes][0][v_min]', with: '5'
    fill_in 'operation[operation_quality_controls_attributes][0][v_max]', with: '100'
    find('.select-dropdown.dropdown-trigger', match: :first).click
    find('ul.dropdown-content li', text: 'Temps', visible: true).click
    fill_in 'operation[operation_quality_controls_attributes][0][duration]', with: '1'
    fill_in 'operation[operation_quality_controls_attributes][0][sample_quantity]', with: '5'
    check 'Contrôle automatique', allow_label_click: true
    click_on 'Ajouter controle qualité'

    select @quality_defect_conformity.name, from: 'operation[operation_quality_controls_attributes][1][quality_defect_id]'
    fill_in 'operation[operation_quality_controls_attributes][1][quantity]', with: '10'
    all('.select-dropdown.dropdown-trigger').last.click
    find('ul.dropdown-content li', text: 'kg', visible: true).click
    fill_in 'operation[operation_quality_controls_attributes][1][sample_quantity]', with: '10'
    all('label', text: 'Contrôle automatique')[1].click
    click_on 'Créer un(e) Operation'
    unless page.has_selector?('nav .user-profile', visible: true)
      sign_in @user
    end

    Apartment::Tenant.switch(@current_company.subdomain) do
      sign_in @user
      current_operation = Operation.last

      find("##{current_operation.name.parameterize}").click
      find('body').send_keys(:end)
      expect(page).to have_text('operation_1')
      expect(page).to have_text(@quality_defect.name)
      expect(page).to have_text('10 kg / 10')
      expect(page).to have_text(@quality_defect_conformity.name)
      expect(page).to have_text('5 / 1h 0m')
    end
  end

  it 'enables me to create Operations machine and Operation-Associations' do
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
    find('#product-structure-trigger').click
    scroll_to find('body')
    expect(page).to have_text('operation 1')

    Apartment::Tenant.switch! @current_company.subdomain
    current_operation = Operation.find_by(name: 'operation 1')

    find("##{'operation 1'.parameterize}").click

    expect(page).to have_text(@machine.name)
    expect(page).to have_text('1 000 / h')
    expect(page).to have_text('0h 18m')

    find("#operation-dropdown-#{current_operation.id}").hover
    find("#add-operation-product-#{current_operation.id}").click

    # Adding operation association
    find('#product_name').click
    fill_in 'product_name', with: @product_2.name[0, 3]
    find('.autocomplete-content').click

    within '.actions' do
      click_button 'commit'
    end
    scroll_to find('body')
    Apartment::Tenant.switch!(@current_company.subdomain.to_s)
    expect(page).to have_text(@product_2.name)
    expect(@product.operations.first&.operation_associations&.count).to eq(1)
    expect(@product.operations.first.operation_associations.first.product_id).to eq(@product_2.id)
  end
end
