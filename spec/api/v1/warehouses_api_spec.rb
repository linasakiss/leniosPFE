require 'rails_helper'

describe '/api/v1/warehouses', type: :request do
  include SpecHelpers
  include ApiHelpers

  before do
    setup_account
    seed_app
    seed_warehouse
    seed_warehouse_products
    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  let(:token) { @app.access_token }

  context '#index' do
    it 'renders warehouses list json' do
      Apartment::Tenant.switch!(@current_company.subdomain)
      get api_v1_warehouses_url, headers: { "Authorization": "Basic #{token}" }
      expect(JSON.parse(response.body)).to match_array(api_json_fixture('warehouses'))
      expect(response).to have_http_status(:ok)
    end
  end

  describe '#show' do
    let(:warehouse_id) { @warehouse.id }
    before { get api_v1_warehouse_url(warehouse_id), headers: { "Authorization": "Basic #{token}" } }

    context 'when warehouse id exist' do
      it 'returns warehouse json' do
        expect(JSON.parse(response.body)).to eq(api_json_fixture('warehouse'))
        expect(response).to have_http_status(:ok)
      end
    end

    context 'when warehouse id does not exist' do
      let(:warehouse_id) { 0 }

      it 'returns status code 404' do
        expect(response).to have_http_status(:not_found)
        expect(response.body).to eq('{"error":"warehouse-not-found"}')
      end
    end
  end

  context 'create' do
    let!(:warehouse) { OpenStruct.new(id: 3, name: 'Jus Fraise', description: '888', note: 'note') }

    it 'creates warehouse in JSON format' do
      post api_v1_warehouses_url, params: {
        warehouse: {
          "name": warehouse.name,
          "description": warehouse.description,
          "note": warehouse.note
        }
      }, headers: { 'Authorization' => "Basic #{token}" }

      expect(JSON.parse(response.body)).to eq(api_json_fixture('create_warehouse'))

      expect(response).to have_http_status(:success)
    end
  end

  context 'update' do
    let!(:warehouse) { OpenStruct.new(id: 1, name: 'Jus Fraise', description: '888', note: 'note') }

    it 'update warehouse in JSON format' do
      patch api_v1_warehouse_url(@warehouse.id), params: {
        warehouse: {
          "name": warehouse.name,
          "description": warehouse.description,
          "note": warehouse.note
        }
      }, headers: { 'Authorization' => "Basic #{token}" }

      expect(JSON.parse(response.body)).to eq(api_json_fixture('create_warehouse'))
      expect(response).to have_http_status(:success)
    end
  end

  context '#update product quantity using quantity' do
    it 'increase in quantity' do
      Apartment::Tenant.switch(@current_company.subdomain) do
        @warehouse.products.find_by(id: @product.id).transactions.create(transactorable_type: 'App', transactorable_id: 1, product_id: @product.id, quantity: 180, transaction_type: 0, date: Time.zone.now)
        patch api_v1_update_product_quantity_warehouse_url(@warehouse.id, @product.id), params: {
          "quantity": 600
        }, as: :json, headers: { "Authorization": "Basic #{token}" }
        updated_quantity = @warehouse.products.find_by(id: @product.id).quantity
        expect(updated_quantity).to eq(600)
      end
    end

    it 'decrease in quantity' do
      Apartment::Tenant.switch(@current_company.subdomain) do
        @warehouse.products.find_by(id: @product.id).transactions.create(transactorable_type: 'App', transactorable_id: 1, product_id: @product.id, quantity: 200, transaction_type: 0, date: Time.zone.now)
        patch api_v1_update_product_quantity_warehouse_url(@warehouse.id, @product.id), params: {
          "quantity": 26
        }, as: :json, headers: { "Authorization": "Basic #{token}" }
        updated_quantity = @warehouse.products.find_by(id: @product.id).quantity
        expect(updated_quantity).to eq(26)
      end
    end
  end

  context '#update_product_quantity using total_weight & piece_weight' do
    it 'increase in quantity' do
      Apartment::Tenant.switch(@current_company.subdomain) do
        @warehouse.products.find_by(id: @product.id).transactions.create(transactorable_type: 'App', transactorable_id: 1, product_id: @product.id, quantity: 200, transaction_type: 0, date: Time.zone.now)
        patch api_v1_update_product_quantity_warehouse_url(@warehouse.id, @product.id), params: {
          "total_weight": 1000,
          "piece_weight": 2
        }, as: :json, headers: { "Authorization": "Basic #{token}" }
        updated_quantity = @warehouse.products.find_by(id: @product.id).quantity
        expect(updated_quantity).to eq(500)
      end
    end

    it 'decrease in quantity' do
      Apartment::Tenant.switch(@current_company.subdomain) do
        @warehouse.products.find_by(id: @product.id).transactions.create(transactorable_type: 'App', transactorable_id: 1, product_id: @product.id, quantity: 500, transaction_type: 0, date: Time.zone.now)
        patch api_v1_update_product_quantity_warehouse_url(@warehouse.id, @product.id), params: {
          "total_weight": 200,
          "piece_weight": 2
        }, as: :json, headers: { "Authorization": "Basic #{token}" }
        updated_quantity = @warehouse.products.find_by(id: @product.id).quantity
        expect(updated_quantity).to eq(100)
      end
    end
  end

  context ' #update warehouses product quantity using quantity' do
    it 'increase in quantity' do
      Apartment::Tenant.switch!(@current_company.subdomain)
      patch update_warehouses_product_quantity_api_v1_warehouses_url, params: {
        "warehouse_ref": @warehouse.reference,
        "product_ref": @product.reference,
        "batch_number": 'VC-250',
        "batch_ref": 'MP-0012',
        "quantity": 600
      }, as: :json, headers: { "Authorization": "Basic #{token}" }
      expect(response).to have_http_status(:ok)
      parsed_response = JSON.parse(response.body)
      expect(parsed_response['quantity']).to eq(600)
    end
  end
end
