require 'rails_helper'

describe '/api/v1/workorders', type: :request do
  include SpecHelpers
  include ApiHelpers

  before do
    setup_account
    seed_app
    seed_customer
    seed_workorder
    @order = @workorder.order
    seed_product
    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  let(:token) { @app.access_token }

  context '#index' do
    it 'renders workorders list json' do
      get api_v1_workorders_url, headers: { "Authorization": "Basic #{token}" }
      expect(JSON.parse(response.body)).to eq(api_json_fixture('workorders'))
    end
  end

  describe '#show' do
    let(:workorder_ref) { @workorder.reference }
    before { get api_v1_workorder_url(workorder_ref), headers: { "Authorization": "Basic #{token}" } }

    context 'when workorder reference exist' do
      it 'returns workorder json' do
        expect(JSON.parse(response.body)).to eq(api_json_fixture('workorder'))
        expect(response).to have_http_status(:ok)
      end
    end

    context 'when workorder reference does not exist' do
      let(:workorder_ref) { 0 }

      it 'returns status code 404' do
        expect(response).to have_http_status(:not_found)
        expect(response.body).to eq('{"error":"workorder-not-found"}')
      end
    end
  end

  describe '#create' do
    context 'creates workorder with order' do
      let!(:order_2) { OpenStruct.new(id: 3, duedate: '2023-11-06T00:00:00.000+01:00', customer_ref: @customer.reference, order_ref: @order.reference, reference: 'AQB346', note: 'order_2', internal: 'false') }
      let!(:workorder_2) { OpenStruct.new(id: 2, product_ref: @product.reference, quantity: 15.0, reference: 'LK85M', number: 24587, name: 'work_2') }

      it 'creates workorder in Json format' do
        post api_v1_workorders_url, params: {
          order: {
            "duedate": order_2.duedate,
            "number": order_2.number,
            "customer_ref": order_2.customer_ref,
            "reference": order_2.order_ref,
            "internal": order_2.internal,
            "note": order_2.note
          }, workorder: {
            "quantity": workorder_2.quantity,
            "product_ref": workorder_2.product_ref,
            "reference": workorder_2.reference,
            "name": workorder_2.name,
            "number": workorder_2.number
          }
        }, headers: { "Authorization": "Basic #{token}" }

        expect(JSON.parse(response.body)).to eq(api_json_fixture('create_workorder'))
        expect(response).to have_http_status(:ok)
      end
    end

    context 'creates workorder without order' do
      let!(:workorder_2) { OpenStruct.new(id: 2, product_ref: @product.reference, duedate: '2023-11-06T00:00:00.000+01:00', quantity: 15.0, reference: 'LK85M', name: 'work_2', number: 24587, status: 'stopping') }

      it 'creates workorder in Json format' do
        post api_v1_workorders_url, params: {
          workorder: {
            "quantity": workorder_2.quantity,
            "reference": workorder_2.reference,
            "product_ref": workorder_2.product_ref,
            "name": workorder_2.name,
            "duedate": workorder_2.duedate,
            "status": workorder_2.status,
            "number": workorder_2.number
          }
        }, headers: { "Authorization": "Basic #{token}" }

        expect(JSON.parse(response.body)).to eq(api_json_fixture('create_workorder_without_order'))
        expect(response).to have_http_status(:ok)
      end
    end
  end

  describe '#update' do
    let!(:workorder_2) { OpenStruct.new(reference: 'AKL87', quantity: 853.0, name: 'work_2', number: 24587, status: 'stopping') }

    it 'update workorder in Json format' do
      Apartment::Tenant.switch!(@current_company.subdomain)

      patch api_v1_workorder_url(@workorder.reference), params: {
        workorder: {
          "reference": workorder_2.reference,
          "quantity": workorder_2.quantity,
          "status": workorder_2.status,
          "number": workorder_2.number
        }
      }, headers: { "Authorization": "Basic #{token}" }
      expect(JSON.parse(response.body)).to eq(api_json_fixture('update_workorder'))
      expect(response).to have_http_status(:ok)
    end
  end

  describe '#close' do
    context 'when workorder reference exist' do
      it 'returns workorder json' do
        Apartment::Tenant.switch!(@current_company.subdomain)

        @workorder.update_column(:produced_quantity, @workorder.quantity)
        @workorder.update_column(:machine_id, nil)
        @workorder.update_column(:status, 'completed')
        post close_workorder_api_v1_workorder_url(@workorder.reference), headers: { "Authorization": "Basic #{token}" }

        expect(@workorder.status).to eq('completed')
        expect(@workorder.quantity).to eq(@workorder.produced_quantity)
        expect(@workorder.machine_id).to eq(nil)
        expect(JSON.parse(response.body)).to eq(api_json_fixture('closed_workorder'))
        expect(response).to have_http_status(:ok)
      end
    end

    context 'when workorder reference does not exist' do
      let(:workorder_reference) { '0lm' }

      it 'returns status code 404' do
        post close_workorder_api_v1_workorder_url('0lm'), headers: { "Authorization": "Basic #{token}" }

        expect(response).to have_http_status(:not_found)
        expect(response.body).to eq('{"error":"workorder-not-found"}')
      end
    end
  end
end
