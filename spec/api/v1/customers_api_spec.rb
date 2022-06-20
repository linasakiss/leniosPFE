require 'rails_helper'

describe '/api/v1/customers', type: :request do
  include SpecHelpers
  include ApiHelpers

  before do
    setup_account
    seed_app
    seed_customer
    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  let(:token) { @app.access_token }

  context '#index' do
    it 'renders customer list json' do
      get api_v1_customers_url, headers: { "Authorization": "Basic #{token}" }
      expect(JSON.parse(response.body)).to eq(api_json_fixture('customers'))
    end
  end

  describe '#show' do
    let!(:customer_uuid) { @customer.uuid }

    context '#when customer_uuid does not exist' do
      let!(:customer_uuid) { 0 }

      it 'returns status code 404' do
        get api_v1_customer_url(customer_uuid), headers: { "Authorization": "Basic #{token}" }
        expect(response).to have_http_status(:not_found)
        expect(response.body).to eq('{"error":"customer-not-found"}')
      end
    end

    context '#when customer_uuid is provided' do
      it 'renders customer json' do
        get api_v1_customer_url(@customer.uuid), headers: { "Authorization": "Basic #{token}" }
        expect(JSON.parse(response.body)).to eq(api_json_fixture('customer'))
      end
    end

    context '#when customer_id is provided' do
      it 'renders customer json' do
        get api_v1_customer_url(@customer.id), headers: { "Authorization": "Basic #{token}" }
        expect(JSON.parse(response.body)).to eq(api_json_fixture('customer'))
      end
    end

    context '#when reference is provided' do
      it 'renders customer json' do
        get api_v1_customer_url(@customer.reference), headers: { "Authorization": "Basic #{token}" }
        expect(JSON.parse(response.body)).to eq(api_json_fixture('customer'))
      end
    end
  end

  context '#create' do
    let!(:customer_2) { OpenStruct.new(id: 2, uuid: '48e31cb5-7ebf-4fbd-8306-af060077f594', reference: 'aaa', name: 'test_create', contact_name: '', telephone: '', email: '', note: '') }
    it 'create customer json' do
      post api_v1_customers_url, params: {
        customer: {
          "id": customer_2.id,
          "uuid": customer_2.uuid,
          "reference": customer_2.reference,
          "name": customer_2.name,
          "contact_name": customer_2.contact_name,
          "telephone": customer_2.telephone,
          "email": customer_2.email,
          "note": customer_2.note
        }
      }, headers: { "Authorization": "Basic #{token}" }
      expect(JSON.parse(response.body)).to eq(api_json_fixture('create_customer'))
    end
  end

  context '#update' do
    let!(:customer_2) { OpenStruct.new(id: 1, uuid: '48e31cb5-7ebf-4fbd-8306-af060077f594', reference: 'aaa', name: 'test_update', contact_name: 'test', telephone: '', email: '', note: '') }
    it 'update customer json' do
      put api_v1_customer_url(@customer.id), params: {
        customer: {
          "id": customer_2.id,
          "uuid": customer_2.uuid,
          "reference": customer_2.reference,
          "name": customer_2.name,
          "contact_name": customer_2.contact_name,
          "telephone": customer_2.telephone,
          "email": customer_2.email,
          "note": customer_2.note
        }
      }, headers: { "Authorization": "Basic #{token}" }
      expect(JSON.parse(response.body)).to eq(api_json_fixture('create_customer'))
    end
  end
end
