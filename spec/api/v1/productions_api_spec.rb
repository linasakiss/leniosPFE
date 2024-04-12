require 'rails_helper'

describe '/api/v1/productions', type: :request do
  include SpecHelpers
  include ApiHelpers

  before do
    setup_account
    seed_app
    seed_product
    seed_machines
    seed_user
    seed_production
    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  let(:token) { @app.access_token }

  context '#index' do
    it 'renders production list json' do
      get api_v1_productions_url, headers: { "Authorization": "Basic #{token}" }

      expect(JSON.parse(response.body)).to eq(api_json_fixture('productions'))
    end
  end

  describe '#show' do
    before { get api_v1_production_url(production_id), headers: { "Authorization": "Basic #{token}" } }
    let(:production_id) { @production.id }

    context '#when production_id does not exist' do
      let(:production_id) { 0 }

      it 'returns status code 404' do
        expect(response).to have_http_status(:not_found)
        expect(response.body).to eq('{"error":"production-not-found"}')
      end
    end

    context '#when production_id exist' do
      it 'renders production json' do
        expect(JSON.parse(response.body)).to eq(api_json_fixture('production'))
      end
    end
  end

  context '#create' do
    let!(:production_2) { OpenStruct.new(id: 2, uuid: '96abb305-3a32-4eb9-b703-662071810be6', number: '0000002', user_id: @user.id, produced_quantity: 50.0, username: @user.full_name, quality: 100.0, end_date: DateTime.current.beginning_of_day, product_id: @product.id, product_name: @product.name, product_ref: @product.reference, machine_id: @machine.id, quantity: 2.5, defective_quantity: 0.0, duration: 2.0, labor_time: 0.0, order_id: 1, workorder_id: 11, reference: 'ref1') }
    it 'create production json' do
      post api_v1_productions_url, params: {
        "uuid": production_2.uuid,
        "number": production_2.number,
        "user_id": production_2.user_id,
        "date": production_2.end_date,
        "product_id": production_2.product_id,
        "product_name": production_2.product_name,
        "product_ref": production_2.product_ref,
        "produced_quantity": production_2.produced_quantity,
        "machine_id": production_2.machine_id,
        "reference": production_2.reference,
        "quantity": production_2.quantity,
        "defective_quantity": production_2.defective_quantity,
        "duration": production_2.duration,
        "labor_time": production_2.labor_time,
        "order_id": production_2.order_id,
        "workorder_id": production_2.workorder_id,
        "consumed_articles": []
      }, headers: { "Authorization": "Basic #{token}" }
      expect(JSON.parse(response.body)).to eq(api_json_fixture('create_production'))
    end
  end

  context '#update' do
    let!(:production_2) { OpenStruct.new(id: 1, uuid: '96abb305-3a32-4eb9-b703-662071810be6', number: '0000002', user_id: @user.id, produced_quantity: 50.0, username: @user.full_name, quality: 100.0, end_date: DateTime.current.beginning_of_day, product_id: @product.id, product_name: @product.name, product_ref: @product.reference, machine_id: @machine.id, quantity: 2.5, defective_quantity: 0.0, duration: 2.0, labor_time: 0.0, order_id: 1, workorder_id: 11, reference: 'ref12') }
    it 'update production json' do
      put api_v1_production_url(@production.id), params: {
        "uuid": production_2.uuid,
        "number": production_2.number,
        "user_id": production_2.user_id,
        "date": production_2.end_date,
        "product_id": production_2.product_id,
        "product_name": production_2.product_name,
        "reference": production_2.reference,
        "produced_quantity": production_2.produced_quantity,
        "product_ref": production_2.product_ref,
        "machine_id": production_2.machine_id,
        "quantity": production_2.quantity,
        "defective_quantity": production_2.defective_quantity,
        "duration": production_2.duration,
        "labor_time": production_2.labor_time,
        "order_id": production_2.order_id,
        "workorder_id": production_2.workorder_id,
        "consumed_articles": []
      }, headers: { "Authorization": "Basic #{token}" }
      expect(JSON.parse(response.body)).to eq(api_json_fixture('create_production'))
    end
  end
end
