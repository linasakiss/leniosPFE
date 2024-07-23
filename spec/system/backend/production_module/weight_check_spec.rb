require 'rails_helper'

RSpec.describe 'Weight Check', js: true do
  include SpecHelpers

  def create_batches_and_transactions
    Apartment::Tenant.switch(@current_company.subdomain) do
      # Batch 1
      @tp1 = create(:inbound_transaction, product: @association1.component, quantity: 1000, warehouse: @warehouse).tap do |transaction|
        @batch1 = create(:batch, product: transaction.product, quantity: transaction.quantity)
        transaction.update_column(:batch_id, @batch1.id)
      end

      # Batch 2
      @tp2 = create(:inbound_transaction, product: @association2.component, quantity: 500, warehouse: @warehouse).tap do |transaction|
        @batch2 = create(:batch, product: transaction.product, quantity: transaction.quantity)
        transaction.update_column(:batch_id, @batch2.id)
      end

      # Batch 3
      @tp3 = create(:inbound_transaction, product: @association3.component, quantity: 300, warehouse: @warehouse).tap do |transaction|
        @batch3 = create(:batch, product: transaction.product, quantity: transaction.quantity)
        transaction.update_column(:batch_id, @batch3.id)
      end

      # Batch 4
      @tp4 = create(:inbound_transaction, product: @association4.component, quantity: 300, warehouse: @warehouse).tap do |transaction|
        @batch4 = create(:batch, product: transaction.product, quantity: transaction.quantity)
        transaction.update_column(:batch_id, @batch4.id)
      end

      # Batch 5
      @tp5 = create(:inbound_transaction, product: @association5.component, quantity: 300, warehouse: @warehouse).tap do |transaction|
        @batch5 = create(:batch, product: transaction.product, quantity: transaction.quantity)
        transaction.update_column(:batch_id, @batch5.id)
      end
    end
  end

  before do
    setup_account_and_sign_in
    Apartment::Tenant.switch!(@current_company.subdomain)

    seed_machine
    seed_scale(machine: @machine)

    seed_product
    seed_packaging(product: @product, quantity: 300)
    @workorder = seed_workorder(product_id: @product.id, machine: @machine, status: 1)

    seed_warehouse
    seed_warehouse_products
    @component1 = create(:raw_material)
    @component2 = create(:raw_material)
    @component3 = create(:raw_material)
    @component4 = create(:raw_material)
    @component5 = create(:raw_material)

    @association1 = seed_association(bom: @workorder.product.default_bom, component_id: @component1.id, final_product_id: @workorder.product.id, proportion: 2, wastable: false, variable_consumption: false, unit: 'pcs', order: 1)
    @association2 = seed_association(bom: @workorder.product.default_bom, component_id: @component2.id, final_product_id: @workorder.product.id, proportion: 0.98, tolerance: 0.1, wastable: false, variable_consumption: false, unit: 'pcs', order: 2)
    @association3 = seed_association(bom: @workorder.product.default_bom, component_id: @component3.id, final_product_id: @workorder.product.id, proportion: 1, wastable: false, variable_consumption: false, unit: 'pcs', order: 1)
    @association4 = seed_association(bom: @workorder.product.default_bom, component_id: @component4.id, final_product_id: @workorder.product.id, proportion: 1, tolerance: 0.2, wastable: false, variable_consumption: false, unit: 'pcs', order: 1)
    @association5 = seed_association(bom: @workorder.product.default_bom, component_id: @component5.id, final_product_id: @workorder.product.id, proportion: 1, tolerance: 0.3, wastable: false, variable_consumption: false, unit: 'pcs', order: 2)

    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'weight not accepted without tolerance', js: true do
    sign_in @user
    Apartment::Tenant.switch!(@current_company.subdomain)

    response_body = { 'stab' => 'ST', 'weight' => '1000', 'unit' => 'g' }.to_json
    response = double('Faraday::Response', body: response_body)

    allow(Faraday).to receive(:get).and_return(response)
    create_batches_and_transactions

    # Generate QR code content for the batch
    qr_details = {
      product_name: @batch1.product.name,
      product_id: @batch1.product.id,
      product_code: @batch1.product.code,
      lot: @batch1.number,
      qty: @batch1.quantity,
      supplier: @batch1.supplier.name
    }.to_json

    visit operator_view_path(@machine)

    click_on 'assignment'
    click_on 'next'
    sleep 2
    fill_in 'smart_scan', with: qr_details

    expect(page).to have_content('Le poids dépasse la plage acceptable')
    expect(page).to have_button('Vérifier le poids')
    expect(page).to have_content('600')
    expect(page).to have_content('600')
    expect(page).to have_content('1.0')

    Apartment::Tenant.switch(@current_company.subdomain) do
      expect(@batch1.quantity).to eq(1000)
      expect(page).to have_content(@batch1.number.to_s)
      expect(page).to have_content(@batch1.product.name.to_s)
      expect(page).to have_content('2')
      expect(page).to have_content(@batch1.name)
    end
  end

  it 'weight not accepted/accepted', js: true do
    sign_in @user
    Apartment::Tenant.switch!(@current_company.subdomain)

    response_body = { 'stab' => 'ST', 'weight' => '1000', 'unit' => 'g' }.to_json
    response = double('Faraday::Response', body: response_body)

    allow(Faraday).to receive(:get).and_return(response)
    create_batches_and_transactions

    # Generate QR code content for the batch
    qr_details = {
      product_name: @batch1.product.name,
      product_id: @batch1.product.id,
      product_code: @batch1.product.code,
      lot: @batch1.number,
      qty: @batch1.quantity,
      supplier: @batch1.supplier.name
    }.to_json

    visit operator_view_path(@machine)

    click_on 'assignment'
    click_on 'next'
    sleep 2
    fill_in 'smart_scan', with: qr_details

    expect(page).to have_content('Le poids dépasse la plage acceptable')
    expect(page).to have_button('Vérifier le poids')
    expect(page).to have_content('600')
    expect(page).to have_content('600')
    expect(page).to have_content('1.0')

    click_on 'Vérifier le poids'

    response_body = { 'stab' => 'ST', 'weight' => '600', 'unit' => 'kg' }.to_json
    response = double('Faraday::Response', body: response_body)

    allow(Faraday).to receive(:get).and_return(response)
    create_batches_and_transactions

    sleep 2

    Apartment::Tenant.switch(@current_company.subdomain) do
      expect(@batch1.quantity).to eq(1000)
      expect(page).to have_content(@batch1.id.to_s)
      expect(page).to have_content(@batch1.number.to_s)
      expect(page).to have_content(@batch1.product.name.to_s)
      expect(page).to have_content('2')
      expect(page).to have_content(@batch1.name)
    end
  end

  it 'Next iteration', js: true do
    sign_in @user
    Apartment::Tenant.switch!(@current_company.subdomain)

    visit operator_view_path(@machine)
    click_on 'assignment'
    click_on 'next'
    click_on 'add_circle_outline'

    expect(page).to have_content('2')
  end

  it 'weight not accepted with tolerance + check order', js: true do
    sign_in @user
    Apartment::Tenant.switch!(@current_company.subdomain)

    response_body = { 'stab' => 'ST', 'weight' => '2000', 'unit' => 'g' }.to_json
    response = double('Faraday::Response', body: response_body)

    allow(Faraday).to receive(:get).and_return(response)
    create_batches_and_transactions

    # Generate QR code content for the batch
    qr_details = {
      product_name: @batch2.product.name,
      product_id: @batch2.product.id,
      product_code: @batch2.product.code,
      lot: @batch2.number,
      qty: @batch2.quantity,
      supplier: @batch2.supplier.name
    }.to_json

    visit operator_view_path(@machine)

    click_on 'assignment'
    click_on 'next'
    sleep 2
    fill_in 'smart_scan', with: qr_details

    expect(page).not_to have_content('Order Not Respected!')
  end

  it 'weight accepted without tolerance', js: true do
    sign_in @user
    Apartment::Tenant.switch!(@current_company.subdomain)

    response_body = { 'stab' => 'ST', 'weight' => '300', 'unit' => 'kg' }.to_json
    response = double('Faraday::Response', body: response_body)

    allow(Faraday).to receive(:get).and_return(response)
    create_batches_and_transactions

    # Generate QR code content for the batch
    qr_details = {
      product_name: @batch3.product.name,
      product_id: @batch3.product.id,
      product_code: @batch3.product.code,
      lot: @batch3.number,
      qty: @batch3.quantity,
      supplier: @batch3.supplier.name
    }.to_json

    visit operator_view_path(@machine)

    click_on 'assignment'
    click_on 'next'
    sleep 2
    fill_in 'smart_scan', with: qr_details

    sleep 2

    Apartment::Tenant.switch(@current_company.subdomain) do
      expect(page).to have_content(@batch3.id.to_s)
      expect(@batch3.name)
      expect(@batch3.quantity).to eq(300)
      expect(page).to have_content(@batch3.product.name.to_s)
      expect(page).to have_content('2')
      expect(page).to have_content(@batch3.number.to_s)
    end
  end

  it 'weight accepted with tolerance', js: true do
    sign_in @user
    Apartment::Tenant.switch!(@current_company.subdomain)

    response_body = { 'stab' => 'ST', 'weight' => '300', 'unit' => 'kg' }.to_json
    response = double('Faraday::Response', body: response_body)

    allow(Faraday).to receive(:get).and_return(response)
    create_batches_and_transactions

    # Generate QR code content for the batch
    qr_details = {
      product_name: @batch4.product.name,
      product_id: @batch4.product.id,
      product_code: @batch4.product.code,
      lot: @batch4.number,
      qty: @batch4.quantity,
      supplier: @batch4.supplier.name
    }.to_json

    visit operator_view_path(@machine)

    click_on 'assignment'
    click_on 'next'
    sleep 2
    fill_in 'smart_scan', with: qr_details

    sleep 2

    Apartment::Tenant.switch(@current_company.subdomain) do
      expect(page).to have_content(@batch4.id.to_s)
      expect(@batch4.name)
      expect(@batch4.quantity).to eq(300)
      expect(page).to have_content(@batch4.product.name.to_s)
      expect(page).to have_content('2')
      expect(page).to have_content(@batch4.number.to_s)
    end
  end

  it 'weight accepted with tolerance + check order', js: true do
    sign_in @user
    Apartment::Tenant.switch!(@current_company.subdomain)

    response_body = { 'stab' => 'ST', 'weight' => '300', 'unit' => 'kg' }.to_json
    response = double('Faraday::Response', body: response_body)

    allow(Faraday).to receive(:get).and_return(response)
    create_batches_and_transactions

    # Generate QR code content for the batch
    qr_details = {
      product_name: @batch5.product.name,
      product_id: @batch5.product.id,
      product_code: @batch5.product.code,
      lot: @batch5.number,
      qty: @batch5.quantity,
      supplier: @batch5.supplier.name
    }.to_json

    visit operator_view_path(@machine)

    click_on 'assignment'
    click_on 'next'
    sleep 2
    fill_in 'smart_scan', with: qr_details

    sleep 2
    expect(page).not_to have_content('Order Not Respected!')
  end
end
