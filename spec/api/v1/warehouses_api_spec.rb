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

  context '#update product quantity using quantity' do
    it 'increase in quantity' do
      Apartment::Tenant.switch(@current_company.subdomain) do
        @warehouse.products.find_by(id: @product.id).transactions.create(transactorable_type: 'App', transactorable_id: 1, product_id: @product.id, quantity: 180, transaction_type: 0, date: Time.zone.now)
        patch api_v1_update_product_quantity_warehouse_url(@warehouse.id), params: {
          "product_id": @product.id,
          "quantity": 600
        }, as: :json, headers: { "Authorization": "Basic #{token}" }
        expect(response.status).to eq(200)
        expect(@warehouse.products.find_by(id: @product.id).quantity).to eq(600)
      end
    end

    it 'decrease in quantity' do
      Apartment::Tenant.switch(@current_company.subdomain) do
        @warehouse.products.find_by(id: @product.id).transactions.create(transactorable_type: 'App', transactorable_id: 1, product_id: @product.id, quantity: 200, transaction_type: 0, date: Time.zone.now)
        patch api_v1_update_product_quantity_warehouse_url(@warehouse.id), params: {
          "product_id": @product.id,
          "quantity": 26
        }, as: :json, headers: { "Authorization": "Basic #{token}" }
        expect(response.status).to eq(200)
        expect(@warehouse.products.find_by(id: @product.id).quantity).to eq(26)
      end
    end
  end

  context '#update_product_quantity using total_weight & piece_weight' do
    it 'increase in quantity' do
      Apartment::Tenant.switch(@current_company.subdomain) do
        @warehouse.products.find_by(id: @product.id).transactions.create(transactorable_type: 'App', transactorable_id: 1, product_id: @product.id, quantity: 200, transaction_type: 0, date: Time.zone.now)
        patch api_v1_update_product_quantity_warehouse_url(@warehouse.id), params: {
          "product_id": @product.id,
          "total_weight": 1000,
          "piece_weight": 2
        }, as: :json, headers: { "Authorization": "Basic #{token}" }
        expect(response.status).to eq(200)
        expect(@warehouse.products.find_by(id: @product.id).quantity).to eq(500)
      end
    end

    it 'decrease in quantity' do
      Apartment::Tenant.switch(@current_company.subdomain) do
        @warehouse.products.find_by(id: @product.id).transactions.create(transactorable_type: 'App', transactorable_id: 1, product_id: @product.id, quantity: 500, transaction_type: 0, date: Time.zone.now)
        patch api_v1_update_product_quantity_warehouse_url(@warehouse.id), params: {
          "product_id": @product.id,
          "total_weight": 200,
          "piece_weight": 2
        }, as: :json, headers: { "Authorization": "Basic #{token}" }
        expect(response.status).to eq(200)
        expect(@warehouse.products.find_by(id: @product.id).quantity).to eq(100)
      end
    end
  end
end
