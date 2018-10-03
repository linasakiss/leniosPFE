require 'rails_helper'

describe 'Transactions', type: 'request' do
  before do
    @user = create(:user)
    @current_company = @user.companies.first
    @warehouse = @current_company.warehouses.create(name: "test", description: "test")
    @product = @current_company.products.create(name: "test", quantity: "8")
    @warehouses_product = WarehousesProduct.create(warehouse_id: @warehouse.id, product_id: @product.id, quantity: 6)
    host! "#{@current_company.subdomain}.example.com"
    sign_in @user
  end

  describe "update transaction" do
    context 'with transaction type in and valid attributes' do
      let!(:transaction) { create(:transaction, quantity: 2, transaction_type: "in", product: @product, warehouse: @warehouse, user: @user) }
      
      it 'updates the record in the database' do
        patch warehouse_transaction_path(@warehouse, transaction), params: { product_name: transaction.product.name, transaction: attributes_for(:transaction, quantity: 3) }
        expect(transaction.reload.quantity).to eq 3.0
      end

      it 'redirects to transaction show' do
        patch warehouse_transaction_path(@warehouse, transaction), params: { product_name: transaction.product.name, transaction: attributes_for(:transaction) }
        expect(response).to redirect_to @warehouse
      end

      it 'update product and warehouse product quantity' do
        patch warehouse_transaction_path(@warehouse, transaction), params: { product_name: transaction.product.name, transaction: attributes_for(:transaction, quantity: 3) }
        expect(transaction.product.reload.quantity).to eq 11
      end

      it 'update warehouse product quantity' do
        patch warehouse_transaction_path(@warehouse, transaction), params: { product_name: transaction.product.name, transaction: attributes_for(:transaction, quantity: 3) }
        expect(@warehouses_product.reload.quantity).to eq 9
      end
    end

    context 'with transaction type out and valid attributes' do
      let!(:transaction) { create(:transaction, quantity: 2, transaction_type: "out", product: @product, warehouse: @warehouse, user: @user) }

      it 'update product quantity' do
        patch warehouse_transaction_path(@warehouse, transaction), params: { product_name: transaction.product.name, transaction: attributes_for(:transaction, quantity: 3) }
        expect(transaction.product.reload.quantity).to eq 5
      end

      it 'update warehouse product quantity' do
        patch warehouse_transaction_path(@warehouse, transaction), params: { product_name: transaction.product.name, transaction: attributes_for(:transaction, quantity: 3) }
        expect(@warehouses_product.reload.quantity).to eq 3
      end
    end
  end
end