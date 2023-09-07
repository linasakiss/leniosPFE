require 'rails_helper'

RSpec.describe 'Testing Batches and allocated products feature', type: :system do
  include SpecHelpers

  def create_batches_and_workorder
    Apartment::Tenant.switch(@current_company.subdomain) do
      # Batch 1
      @tp1 = create(:inbound_transaction, product: @association1.component, quantity: 1000, warehouse: @warehouse).tap do |transaction|
        transaction.update_column(:batch_id, create(:batch, product: transaction.product, quantity: transaction.quantity).id)
      end
      # Batch 2
      @tc1 = create(:inbound_transaction, product: @association2.component, quantity: 120, warehouse: @warehouse).tap do |transaction|
        transaction.update_column(:batch_id, create(:batch, product: transaction.product, quantity: transaction.quantity).id)
      end
      # Batch 3
      @tc2 =  create(:inbound_transaction, product: @association2.component, quantity: 950, warehouse: @warehouse).tap do |transaction|
        transaction.update_column(:batch_id, create(:batch, product: transaction.product, quantity: transaction.quantity).id)
      end

      @workorder = create(:workorder, product: @product, quantity: 100, machine: nil)
    end
  end

  before do
    setup_account_and_sign_in
    seed_warehouse
    seed_warehouse_products
    seed_machine
    @user.add_role(:production_admin)

    Apartment::Tenant.switch(@current_company.subdomain) do
      @components = Array.new(2) { |index| create(:raw_material, name: "component-#{index + 1}") }

      @association1 = seed_association(component_id: @components.first.id, final_product_id: @product.id, proportion: 2, wastable: false, variable_consumption: false, unit: 'pcs')
      @association2 = seed_association(component_id: @components.last.id, final_product_id: @product.id, proportion: 10, wastable: false, variable_consumption: false, unit: 'pcs')
    end
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  xit 'enables me to add transactions with Batch', js: true do
    # 1) Inbound Transactions
    visit warehouse_path(@warehouse)

    click_on 'Entrée en stock'
    check 'transaction[batch_sync_link]', allow_label_click: true
    sleep(0.5)

    select @association1.component.name, from: 'transaction[product_id]'
    fill_in 'transaction[quantity]', with: '1000'
    click_button 'Entrée en stock'

    click_on 'Entrée en stock'
    check 'transaction[batch_sync_link]', allow_label_click: true
    sleep(0.5)

    select @association2.component.name, from: 'transaction[product_id]'
    fill_in 'transaction[quantity]', with: '200'
    click_button 'Entrée en stock'

    visit batches_path

    expect(page).to have_text('1 000')
    expect(page).to have_text(@association1.component.name)

    expect(page).to have_text(200)
    expect(page).to have_text(@association2.component.name)

    # 1) Outbound Transactions
    visit warehouse_path(@warehouse)

    click_on 'Sortie de stock'
    check 'transaction[batch_sync_link]', allow_label_click: true
    sleep(0.5)

    select @association2.component.name, from: 'transaction[product_id]'
    Apartment::Tenant.switch(@current_company.subdomain) do
      @last_batch = Batch.last.id
      select @last_batch, from: 'transaction[batch_id]'
    end

    fill_in 'transaction[quantity]', with: '50'
    click_button 'Sortie de stock'

    visit batch_path(@last_batch)

    expect(page).to have_text(150) # Batch quantity
    expect(page).to have_text(50) # Outbound transaction quantity
    expect(page).to have_text(200) # Inbound transaction quantity
  end

  it 'enables allocating products on workorders', js: true do
    create_batches_and_workorder

    visit schedule_workorder_manufacturing_workorder_path(@workorder)

    expect(page).to have_text(@association1.component.name)
    expect(page).to have_text('200') # total requested quantity for component 1
    expect(page).to have_text(@association2.component.name)
    expect(page).to have_text('1 000') # total requested quantity for component 2

    within "#workorder-component-inline-#{@association1.id}" do
      check 'assign-batch', allow_label_click: true
      click_button 'Allouer' # Allocate Batch 1
    end

    within "#workorder-component-inline-#{@association2.id}" do
      check 'assign-batch', allow_label_click: true
      fill_in 'allocated_product[quantity]', with: 100
      click_button 'Allouer' # Allocate Batch 2

      Apartment::Tenant.switch!(@current_company.subdomain)
      batch_name = Batch.find(@tc2.batch_id).name
      within "#allocated-products-#{@association2.id}" do
        select batch_name, from: 'allocated_product[batch_id]'
        click_button 'Allouer' # Allocate Batch 3
        sleep(0.5)
      end
    end

    # Batch 1
    visit batch_path(id: @tp1.batch_id)
    expect(page).to have_text('1 000') # Batch quantity
    expect(page).to have_text('200') # Allocated quantity

    # Batch 2
    visit batch_path(id: @tc1.batch_id)
    expect(page).to have_text('120') # Batch quantity
    expect(page).to have_text('100') # Allocated quantity

    # Batch 3
    visit batch_path(id: @tc2.batch_id)
    expect(page).to have_text('950') # Batch quantity
    expect(page).to have_text('900') # Allocated quantity
  end

  it 'creates and updates transactions for allocated products' do
    create_batches_and_workorder

    # Create production to trigger consumed_articles creation
    Apartment::Tenant.switch(@current_company.subdomain) do
      @workorder.allocated_products.create(product: @association1.component, batch_id: @tp1.batch_id, quantity: 200, association_id: @association1.id)
      @workorder.allocated_products.create(product: @association2.component, batch_id: @tc1.batch_id, quantity: 30, association_id: @association2.id)
      @workorder.allocated_products.create(product: @association2.component, batch_id: @tc2.batch_id, quantity: 900, association_id: @association2.id)

      Production.create!(workorder: @workorder, product: @product, quantity: 1, machine: @machine, user: @user, duration: 8)
    end

    # Batch 1
    visit batch_path(id: @tp1.batch_id)
    expect(page).to have_text('998') # Batch quantity
    expect(page).to have_text('198') # Allocated quantity
    expect(page).to have_text('1 000') # Inbound transaction
    expect(page).to have_text('2') # Onbound transaction
    expect(page).to have_text('Production # 1') # transactionable link | Production 1

    # Batch 2
    visit batch_path(id: @tc1.batch_id)
    expect(page).to have_text('110') # Batch quantity
    expect(page).to have_text('20') # Allocated quantity
    expect(page).to have_text('120') # Inbound transaction
    expect(page).to have_text('10') # Onbound transaction
    expect(page).to have_text('Production # 1') # transactionable link | Production 1

    # Batch 3
    visit batch_path(id: @tc2.batch_id)
    expect(page).to have_text('950') # Batch quantity
    expect(page).to have_text('900') # Allocated quantity
    expect(page).to have_no_text('Production # 1')

    Apartment::Tenant.switch(@current_company.subdomain) do
      @last_production = Production.create!(workorder: @workorder, product: @product, quantity: 98, machine: @machine, user: @user, duration: 8)
    end

    # Batch 1
    visit batch_path(id: @tp1.batch_id)
    expect(page).to have_text('802') # Batch quantity
    expect(page).to have_text(' 2 ') # Allocated quantity
    expect(page).to have_text('1 000') # Inbound transaction
    expect(page).to have_text('2') # Outound transaction
    expect(page).to have_text('Production # 1') # transactionable link | Production 1
    expect(page).to have_text('196') # Outbound transaction
    expect(page).to have_text('Production # 2') # transactionable link | Production 1

    # Batch 2
    visit batch_path(id: @tc1.batch_id)
    expect(page).to have_text('90') # Batch quantity
    expect(page).to have_text('0') # Allocated quantity
    expect(page).to have_text('120') # Inbound transaction
    expect(page).to have_text('10') # Outbound transaction
    expect(page).to have_text('Production # 1') # transactionable link | Production 1
    expect(page).to have_text('20') # Outbound transaction
    expect(page).to have_text('Production # 2') # transactionable link | Production 1

    # Batch 3
    visit batch_path(id: @tc2.batch_id)
    expect(page).to have_text('50') # Batch quantity
    expect(page).to have_text('0') # Allocated quantity
    expect(page).to have_text('900') # Outbound transaction
    expect(page).to have_text('Production # 2')

    # When updating the production quantity. Some Transactions should update

    Apartment::Tenant.switch!(@current_company.subdomain)
    @last_production.update(quantity: 99)

    # Batch 1
    visit batch_path(id: @tp1.batch_id)
    expect(page).to have_text('800') # Batch quantity
    expect(page).to have_text('0') # Allocated quantity
    expect(page).to have_text('1 000') # Inbound transaction
    expect(page).to have_text('2') # Outbound transaction
    expect(page).to have_text('Production # 1') # transactionable link | Production 1
    expect(page).to have_text('198') # Outbound transaction
    expect(page).to have_text('Production # 2') # transactionable link | Production 1

    # Batch 2
    visit batch_path(id: @tc1.batch_id)
    expect(page).to have_text('90') # Batch quantity
    expect(page).to have_text('0') # Allocated quantity
    expect(page).to have_text('120') # Inbound transaction
    expect(page).to have_text('10') # Outbound transaction
    expect(page).to have_text('Production # 1') # transactionable link | Production 1
    expect(page).to have_text('20') # Outbound transaction
    expect(page).to have_text('Production # 2') # transactionable link | Production 1

    # Batch 3
    visit batch_path(id: @tc2.batch_id)
    expect(page).to have_text('50') # Batch quantity
    expect(page).to have_text('0') # Allocated quantity
    expect(page).to have_text('900') # Outbound transaction
    expect(page).to have_text('Production # 2')
  end
end
