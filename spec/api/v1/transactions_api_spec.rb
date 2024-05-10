require 'rails_helper'

describe '/api/v1/transactions', type: :request do
  include SpecHelpers
  include ApiHelpers

  before do
    setup_account
    Apartment::Tenant.switch!(@current_company.subdomain)
    seed_app
    seed_warehouse
    seed_product
    seed_user
    seed_transactions
    seed_custom_properties('Transaction')
    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  let(:token) { @app.access_token }

  describe '#index' do
    it 'returns all transactions' do
      get api_v1_transactions_url, headers: { "Authorization": "Basic #{token}" }

      expect(JSON.parse(response.body)).to eq(api_json_fixture('transactions'))
      expect(response).to have_http_status(:ok)
    end
  end

  describe '#show' do
    let(:transaction_id) { @transaction.id }
    before { get api_v1_transaction_url(transaction_id), headers: { "Authorization": "Basic #{token}" } }

    context 'when transaction id exist' do
      it 'returns transaction json' do
        expect(JSON.parse(response.body)).to eq(api_json_fixture('transaction'))
        expect(response).to have_http_status(:ok)
      end
    end

    context 'when transaction id does not exist' do
      let(:transaction_id) { 0 }

      it 'returns status code 404' do
        expect(response).to have_http_status(:not_found)
        expect(response.body).to eq('{"error":"transaction-not-found"}')
      end
    end
  end

  describe '#create' do
    let!(:transaction_now) { OpenStruct.new(id: 2, remaining_quantity: 130.0, quantity: 130.0, transaction_type: 'in', product_id: @product.id, date: DateTime.current.beginning_of_day, warehouse_id: @warehouse.id, note: 'trial', transactorable_type: 'User', transactorable_id: @user.id, reference: 'REF1TEST', custom_properties: { @custom_property.label.to_s => 'Standard' }) }
    it 'creates transaction' do
      post api_v1_transactions_url, params: {
        "quantity": transaction_now.quantity,
        "transaction_type": transaction_now.transaction_type,
        "note": transaction_now.note,
        "reference": transaction_now.reference,
        "date": transaction_now.date,
        "product_ref": @product.reference,
        "#{@custom_property.label}": transaction_now.custom_properties[@custom_property.label.to_s],
        "warehouse_ref": @warehouse.reference
      }, headers: { "Authorization": "Basic #{token}" }
      expect(JSON.parse(response.body)).to eq(api_json_fixture('create_transaction'))
      expect(response).to have_http_status(:success)
    end
  end

  describe '#create' do
    let!(:transaction_now) { OpenStruct.new(id: 2, remaining_quantity: 130.0, quantity: 130.0, transaction_type: 'in', product_id: @product.id, date: DateTime.current.beginning_of_day, warehouse_id: @warehouse.id, note: 'trial', transactorable_type: 'User', transactorable_id: @user.id, reference: 'REF1TEST', custom_properties: { @custom_property.label.to_s => 'Standard' }, batch_ref: 'FGDH', batch_number: 'RFET') }
    it 'creates transaction with batch' do
      post api_v1_transactions_url, params: {
        "quantity": transaction_now.quantity,
        "transaction_type": transaction_now.transaction_type,
        "note": transaction_now.note,
        "reference": transaction_now.reference,
        "date": transaction_now.date,
        "product_ref": @product.reference,
        "#{@custom_property.label}": transaction_now.custom_properties[@custom_property.label.to_s],
        "warehouse_ref": @warehouse.reference,
        "batch_attributes":
          { 'batch_ref': transaction_now.batch_ref,
            'number': transaction_now.batch_number }
      }, headers: { "Authorization": "Basic #{token}" }
      expect(JSON.parse(response.body)).to eq(api_json_fixture('create_transaction'))
      expect(response).to have_http_status(:success)
    end
  end

  describe '#update' do
    let(:transaction_now) { OpenStruct.new(id: 1, remaining_quantity: 130.0, quantity: 130.0, transaction_type: 'in', date: DateTime.current.beginning_of_day, note: 'trial', transactorable_type: 'User', transactorable_id: @user.id, uuid: '2eb1c8a6-7cb5-4764-9745-b61854b02e2e', reference: 'REF1TEST', custom_properties: { @custom_property.label.to_s => 'Standard updated' }, batch_ref: 'FDS', batch_number: 'EZA') }
    it 'update transaction with batch ' do
      @new_warehouse = seed_warehouse
      patch api_v1_transaction_url(@transaction.id), params: {
        "quantity": transaction_now.quantity,
        "transaction_type": transaction_now.transaction_type,
        "note": transaction_now.note,
        "reference": transaction_now.reference,
        "date": transaction_now.date,
        "product_ref": @product.reference,
        "#{@custom_property.label}": transaction_now.custom_properties[@custom_property.label.to_s],
        "warehouse_ref": @new_warehouse.reference,
        "batch_attributes":
          { 'batch_ref': transaction_now.batch_ref,
            'number': transaction_now.batch_number }
      }, headers: { "Authorization": "Basic #{token}" }

      expect(JSON.parse(response.body)).to eq(api_json_fixture('update_transaction'))
      expect(response).to have_http_status(:success)
    end
  end
end
