require 'rails_helper'

describe '/api/v1/transactions', type: :request do
  include SpecHelpers
  include ApiHelpers

  before do
    setup_account
    seed_app
    seed_warehouse
    seed_product
    seed_user
    seed_transactions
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
    let!(:transaction_now) { OpenStruct.new(id: 2, remaining_quantity: 130.0, quantity: 130.0, transaction_type: 'in', product_id: @product.id, date: DateTime.current.beginning_of_day, warehouse_id: @warehouse.id, note: 'trial', transactorable_type: 'User', transactorable_id: @user.id) }

    it 'creates transaction in Json format' do
      post api_v1_transactions_url, params: {
        transaction: {
          "quantity": transaction_now.quantity,
          "transaction_type": transaction_now.transaction_type,
          "product_id": transaction_now.product_id,
          "warehouse_id": transaction_now.warehouse_id,
          "note": transaction_now.note,
          "date": transaction_now.date,
          "transactorable_type": transaction_now.transactorable_type,
          "transactorable_id": transaction_now.transactorable_id
        }
      }, headers: { "Authorization": "Basic #{token}" }

      expect(JSON.parse(response.body)).to eq(api_json_fixture('create_transaction'))
      expect(response).to have_http_status(:success)
    end
  end

  describe '#update' do
    let(:transaction_now) { OpenStruct.new(id: 1, remaining_quantity: 130.0, quantity: 130.0, transaction_type: 'in', product_id: @product.id, date: DateTime.current.beginning_of_day, warehouse_id: @warehouse.id, note: 'trial', transactorable_type: 'User', transactorable_id: @user.id, uuid: '2eb1c8a6-7cb5-4764-9745-b61854b02e2e') }

    it 'update transaction in Json ' do
      patch api_v1_transaction_url(@transaction.id), params: {
        transaction: {
          "uuid": transaction_now.uuid,
          "quantity": transaction_now.quantity,
          "transaction_now_type": transaction_now.transaction_now_type,
          "product_id": transaction_now.product_id,
          "warehouse_id": transaction_now.warehouse_id,
          "note": transaction_now.note,
          "date": transaction_now.date,
          "transactorable_type": transaction_now.transactorable_type,
          "transactorable_id": transaction_now.transactorable_id
        }
      }, headers: { "Authorization": "Basic #{token}" }

      expect(JSON.parse(response.body)).to eq(api_json_fixture('create_transaction'))
      expect(response).to have_http_status(:success)
    end
  end
end
