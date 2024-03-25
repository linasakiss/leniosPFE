require 'rails_helper'

describe 'Transactions', type: 'request' do
  include SpecHelpers

  around(:each) do |example|
    setup_account_and_sign_in
    Apartment::Tenant.switch(@current_company.subdomain) do
      example.run
    end
  end

  before do
    host! "#{@current_company.subdomain}.lvh.me"
    @warehouse = Warehouse.create(name: 'test', description: 'test')
    @product = Product.create(name: 'test', quantity: '8')
    @warehouses_product = WarehousesProduct.create(warehouse_id: @warehouse.id, product_id: @product.id, quantity: 6)
    seed_custom_properties('Transaction')
  end

  describe 'update transaction' do
    context 'with transaction type in and valid attributes' do
      let!(:transaction) { create(:transaction, quantity: 2, transaction_type: 'in', product: @product, warehouse: @warehouse, transactorable_type: 'User', transactorable_id: @user.id, custom_properties: { @custom_property.label.to_s => 'Standard' }) }
      it 'updates the record in the database' do
        patch warehouse_transaction_path(@warehouse, transaction), params: { product_name: transaction.product.name, transaction: attributes_for(:transaction, quantity: 3, @custom_property.label.to_s => 'Standard Updated') }
        expect(transaction.reload.quantity).to eq 3.0
        expect(transaction.reload.custom_properties[@custom_property.label.to_s]).to eq 'Standard Updated'
      end

      it 'redirects to warehouse show' do
        patch warehouse_transaction_path(@warehouse, transaction), params: { product_name: transaction.product.name, transaction: attributes_for(:transaction, quantity: 25) }
        sleep(1)
        expect(response).to redirect_to @warehouse
      end

      it 'update product and warehouse product quantity' do
        patch warehouse_transaction_path(@warehouse, transaction), params: { product_name: transaction.product.name, transaction: attributes_for(:transaction, quantity: 3) }
        expect(transaction.product.reload.quantity).to eq 9
      end

      it 'update warehouse product quantity' do
        patch warehouse_transaction_path(@warehouse, transaction), params: { product_name: transaction.product.name, transaction: attributes_for(:transaction, quantity: 3) }
        expect(@warehouses_product.reload.quantity).to eq 9
      end
    end

    context 'with transaction type out and valid attributes' do
      let!(:transaction) { create(:transaction, quantity: 2, transaction_type: 'out', product: @product, warehouse: @warehouse, transactorable_type: 'User', transactorable_id: @user.id, custom_properties: { @custom_property.label.to_s => 'Standard' }) }

      it 'update product quantity' do
        patch warehouse_transaction_path(@warehouse, transaction), params: { product_name: transaction.product.name, transaction: attributes_for(:transaction, quantity: 3, @custom_property.label.to_s => 'Standard Updated') }
        expect(transaction.product.reload.quantity).to eq 3
        expect(transaction.reload.custom_properties[@custom_property.label.to_s]).to eq 'Standard Updated'
      end

      it 'update warehouse product quantity' do
        patch warehouse_transaction_path(@warehouse, transaction), params: { product_name: transaction.product.name, transaction: attributes_for(:transaction, quantity: 3) }
        expect(@warehouses_product.reload.quantity).to eq 3
      end
    end
  end
end
