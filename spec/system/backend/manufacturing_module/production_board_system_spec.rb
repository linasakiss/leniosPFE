require 'rails_helper'

RSpec.describe 'Production board Feature', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    @user.add_role(:production_admin)
    seed_product
    seed_customer
    seed_machine
    seed_area
    seed_function
    seed_operator
    seed_shift
    seed_operator_allocation
    seed_order(@customer)
    Apartment::Tenant.switch(@current_company.subdomain) do
      @order.workorders.create(product: @product, quantity: 1298, user_id: @user.id)
      @order.workorders.create(product: @product, quantity: 2020, user_id: @user.id, machine_id: @machine.id)
      seed_user
      @user.add_role(:production_admin)
    end
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to view pending workorders' do
    visit production_board_path

    within '.pending-cards' do
      expect(page).to have_text('1 298')
      expect(page).to have_text(@product.name)
    end
  end

  it 'enables me to add production without a workorder' do
    seed_machine
    visit production_board_path
    sign_in @user
    click_link 'Ajouter une production'

    fill_in 'production[quantity]', with: 1500
    fill_in 'duration_hours', with: 2
    fill_in 'duration_minutes', with: 30

    select @product.name, from: 'production_product_id'
    select @machine.name, from: 'production_machine_id'

    click_on id: 'submit-production'

    visit '/productions'

    expect(page).to have_text(@product.name)
    expect(page).to have_text('1 500')
    expect(page).to have_text('2 h 30 m')
  end

  it 'enables me to launch a production + waste + operation' do
    visit products_navigator_path(@product)

    # adding operation

    find('#product-structure-trigger').click

    within "##{dom_id(@product)}" do
      click_on '+ Opération'
    end

    fill_in 'operation[name]', with: 'operation 1'
    click_on 'Créer un(e) Operation'

    # adding product + component

    find('#product-structure-trigger').click

    within "##{dom_id(@product)}" do
      find('.add-component').click
    end

    fill_in 'product', with: 'component-a-1'
    find('#proprtion-1-2').click
    find('label[for="association_wastable"]').click

    click_on 'Ajouter Matiere Premiere'

    find('#product-structure-trigger').click
    expect(page).to have_text('component-a-1')
    expect(page).to have_text('0.5')

    Apartment::Tenant.switch(@current_company.subdomain) do
      @component_1_id = Association.last.id
    end

    visit production_board_path
    sign_in @user
    # to improve the manual launch of the machine in the future
    within find('.machines') do
      find('#stop-suspend-production').click
      find('.btn-small.light-green.modal-trigger').click
    end
    fill_in 'duration_hours', with: 1, visible: true
    fill_in 'duration_minutes', with: 30
    fill_in 'production[quantity]', with: 10.00
    fill_in 'production[wastes_attributes][0][quantity]', with: 5.3

    click_on 'Ajouter Production'

    expect(page).to have_text('Rapport de Production a été ajouté avec succés')

    # Go to productions index

    visit productions_path

    Apartment::Tenant.switch(@current_company.subdomain) do
      click_on Production.last.batch_number
    end

    expect(page).to have_text('1 h 30 m')
    expect(page).to have_text('10')
    expect(page).to have_text(@product.name)
    expect(page).to have_text('5,3')
    expect(page).to have_text('component-a-1')
    expect(page).to have_text('pcs')
  end

  it 'enables me to add an internal workorder' do
    visit production_board_path

    click_link 'add_circle_outline'

    fill_in 'order[duedate]', with: 'Sep 30, 2020'
    fill_in 'order[note]', with: 'note'
    find('select[name="order[workorders_attributes][0][product_id]"]').select(@product.name)
    fill_in 'order[workorders_attributes][0][quantity]', with: '5'

    click_button 'commit'
    sign_in @user

    expect(page).to have_text('Commande interne a été ajouté avec succèss')

    within '.internal-workorders-cards' do
      expect(page).to have_text(@product.name)
      expect(page).to have_text('note')
      expect(page).to have_text('5')
      expect(page).to have_text('30 sept')
    end
  end

  it 'enables me to edit  quantity of internal  workorder' do
    visit production_board_path

    click_link 'add_circle_outline'
    fill_in 'order[duedate]', with: 'Sep 30, 2020'
    fill_in 'order[note]', with: 'note'
    find('select[name="order[workorders_attributes][0][product_id]"]').select(@product.name)
    fill_in 'order[workorders_attributes][0][quantity]', with: '500000'

    click_button 'commit'
    sign_in @user

    within '.internal-workorders-cards' do
      # find('#edit_workorder').click
      # find('.on_the_spot_editing').click
      # sleep(0.5)
      find('.best_in_place').click

      fill_in 'quantity', with: '199'
    end

    find('.internal-workorders-cards').click

    within '.internal-workorders-cards' do
      expect(page).to have_text('199')
    end
  end

  it 'enables me to remove an internal workorder' do
    visit production_board_path

    click_link 'add_circle_outline'
    fill_in 'order[duedate]', with: 'Sep 30, 2020', wait: 3
    fill_in 'order[note]', with: 'note'
    find('select[name="order[workorders_attributes][0][product_id]"]').select(@product.name)
    fill_in 'order[workorders_attributes][0][quantity]', with: '5'
    click_button 'commit'

    Apartment::Tenant.switch!(@current_company.subdomain)
    sign_in @user
    @user.add_role(:administrator)
    find('.internal')

    find("##{dom_id(Workorder.last)}").click

    click_on 'delete', wait: 3
    accept_alert

    within '.internal-workorders-cards' do
      expect(page).to_not have_text('Qte. à produire : 5')
      expect(page).to_not have_text(@product.name)
      expect(page).to_not have_text('note')
      expect(page).to_not have_text('30 sept')
    end
  end

  it 'prevent users to delete product that has a workorder' do
    visit products_path
    sign_in @user
    Apartment::Tenant.switch! @current_company.subdomain
    @user.add_role(:administrator)
    click_on 'delete', wait: 3
    accept_alert

    expect(page).to have_text("Vous ne pouvez pas supprimer l'enregistrement parce que les ofs dépendants existent")
  end

  it 'prevent users to delete product that has a Transaction' do
    seed_warehouse
    Apartment::Tenant.switch(@current_company.subdomain) do
      Transaction.new(product_id: @product.id, quantity: 588, warehouse_id: @warehouse.id, transactorable_type: 'User', transactorable_id: @user.id, transaction_type: 'in').save
      @order.workorders.destroy_all
    end

    visit products_path
    sign_in @user
    Apartment::Tenant.switch! @current_company.subdomain
    @user.add_role(:administrator)
    click_on 'delete', wait: 3
    accept_alert

    expect(page).to have_text("Vous ne pouvez pas supprimer l'enregistrement parce que les mouvement de stock dépendants existent")
  end

  it 'prevent users to delete product that has a Production' do
    visit products_path
    Apartment::Tenant.switch(@current_company.subdomain) do
      @order.workorders.destroy_all
    end
    seed_production(product_id: @product.id)
    sign_in @user
    Apartment::Tenant.switch! @current_company.subdomain
    @user.add_role(:administrator)
    click_on 'delete', wait: 3
    accept_alert

    expect(page).to have_text("Vous ne pouvez pas supprimer l'enregistrement parce que les productions dépendants existent")
  end

  it 'prevent users to delete product that has a les demand line items' do
    visit products_path
    Apartment::Tenant.switch(@current_company.subdomain) do
      DemandLineItem.new(product_id: @product.id, quantity: 215, order_id: @order.id).save
      @order.workorders.destroy_all
    end
    sign_in @user
    Apartment::Tenant.switch! @current_company.subdomain
    @user.add_role(:administrator)
    click_on 'delete', wait: 3
    accept_alert

    expect(page).to have_text("Vous ne pouvez pas supprimer l'enregistrement parce que les eléments de campagne de demande dépendants existent")
  end

  it 'enables me to duplicate an internal workorder' do
    visit production_board_path

    click_link 'add_circle_outline'
    fill_in 'order[duedate]', with: 'Sep 30, 2020'
    fill_in 'order[note]', with: 'note'
    find('select[name="order[workorders_attributes][0][product_id]"]').select(@product.name)
    fill_in 'order[workorders_attributes][0][quantity]', with: '5000'

    click_button 'commit'
    sign_in @user

    within '.internal-workorders-cards' do
      click_on @product.name
    end

    sleep(0.5)

    within '#modal-workorder' do
      find('.collapsible-header', text: 'Dupliquer le Bon de travail').click
      find('#workorder_quantity', visible: false).fill_in(with: 3000)
    end

    click_button 'commit'
    sign_in @user
    within '#pending-workorders' do
      expect(page).to have_text('3 000')
      expect(page).to have_text('2 000')
      expect(page).to have_text(@product.name)
      expect(page).to have_text('note')
      expect(page).to have_text('30 sept')
    end
  end

  it 'enables me to add an allocation' do
    visit operator_allocations_path(@shift.id, @area.id)

    check 'absent-check', allow_label_click: true

    find('#operator-select').select(@operator.full_name)
    find('#function-select').select(@function.name)
    fill_in 'operator_allocation[from]', with: Time.zone.now
    fill_in 'operator_allocation[to]', with: (Time.zone.now + 6.hours)

    click_button 'commit'

    expect(page).to have_content(@operator.full_name)
    expect(page).to have_content(@function.name)
  end

  it 'enables me to edit an allocation' do
    visit edit_operator_allocation_path(@operator_allocation, @area.id, date: Time.zone.now)

    check 'absent-check', allow_label_click: true

    find('#operator-select').select(@operator.full_name)
    find('#function-select').select(@function.name)
    fill_in 'operator_allocation[from]', with: Time.zone.now + 1.hour
    fill_in 'operator_allocation[to]', with: Time.zone.now + 5.hours

    click_button 'commit'

    expect(page).to have_content(@operator.full_name)
    expect(page).to have_content(@function.name)
  end

  it 'enable me to close external workorder' do
    Apartment::Tenant.switch! @current_company.subdomain

    workorder = @order.workorders.first
    new_quantity = workorder.quantity - 1
    seed_production(product_id: workorder.product.id, workorder_id: workorder.id, quantity: new_quantity)

    visit production_board_path

    within '.workorders-cards' do
      click_on workorder.product.name
    end

    sleep(0.5)
    click_on 'check'
    accept_alert
    expect(page).to have_text(formatted_number(workorder.quantity))
    expect(page).to have_text(1)
    expect(page).to have_text(workorder.product.name)
    Apartment::Tenant.switch! @current_company.subdomain

    workorder.reload

    expect(workorder.produced_quantity).to eq(new_quantity)
    expect(workorder.quantity).to eq(new_quantity + 1)
    expect(workorder.status).to eq('completed')
    expect(workorder.machine_id).to eq(nil)
  end

  it 'enable me to close internal workorder' do
    Apartment::Tenant.switch! @current_company.subdomain

    workorder = @order.workorders.first
    new_quantity = workorder.quantity - 10
    workorder.update(internal: true)
    seed_production(product_id: workorder.product.id, workorder_id: workorder.id, quantity: new_quantity)

    visit production_board_path

    within '.internal-workorders-cards' do
      click_on workorder.product.name
    end

    sleep(0.5)
    click_on 'check'
    accept_alert

    expect(page).to have_text(formatted_number(workorder.quantity))
    expect(page).to have_text(1)
    expect(page).to have_text(workorder.product.name)
    Apartment::Tenant.switch! @current_company.subdomain

    workorder.reload

    expect(workorder.produced_quantity).to eq(new_quantity)
    expect(workorder.quantity).to eq(new_quantity + 10)
    expect(workorder.status).to eq('completed')
    expect(workorder.machine_id).to eq(nil)
  end
end
