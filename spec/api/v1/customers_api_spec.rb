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
    before { get api_v1_customer_url(customer_id), headers: { "Authorization": "Basic #{token}" } }
    let(:customer_id) { @customer.id }

    context '#when customer_id does not exist' do
      let(:customer_id) { 0 }

      it 'returns status code 404' do
        expect(response).to have_http_status(:not_found)
        expect(response.body).to eq('{"error":"customer-not-found"}')
      end
    end

    context '#when customer_id exist' do
      it 'renders customer json' do
        expect(JSON.parse(response.body)).to eq(api_json_fixture('customer'))
      end

    end
  end

  context '#create' do
    let!(:customer_2) { OpenStruct.new(name: 'test_create', contact_name: '', telephone: '', email: '', note: '') }
    it 'create customer json' do
      post api_v1_customers_url, params: {
        customer: {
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
    let!(:customer_2) { OpenStruct.new(name: 'test_update', contact_name: 'test', telephone: '', email: '', note: '') }
    it 'update customer json' do
      post api_v1_customers_url(@customer.id), params: {
        customer: {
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
