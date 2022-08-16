require 'rails_helper'

describe '/api/v1/suppliers', type: :request do
  include SpecHelpers
  include ApiHelpers

  before do
    setup_account
    seed_app
    seed_supplier
    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  let(:token) { @app.access_token }

  context '#create' do
    let!(:supplier) { OpenStruct.new(id: 2, uuid: 'fbddc1d4-14bc-4236-98f9-5015b2da4bcb', name: 'company_test', contact_name: 'first supplier', email: 'test1234@gmail.com', telephone: '20202020', portal_url: 'example.url.com') }
    it 'create supplier json' do
      post api_v1_suppliers_url, params: {
        supplier: {
          "name": supplier.name,
          "contact_name": supplier.contact_name,
          "email": supplier.email,
          "telephone": supplier.telephone,
          "portal_url": supplier.portal_url,
          "uuid": supplier.uuid
        }
      }, headers: { "Authorization": "Basic #{token}" }
      expect(JSON.parse(response.body)).to eq(api_json_fixture('create_supplier'))
      expect(response).to have_http_status(:ok)
    end
  end

  context '#index' do
    it 'renders supplier list json' do
      get api_v1_suppliers_url, headers: { "Authorization": "Basic #{token}" }

      expect(JSON.parse(response.body)).to eq(api_json_fixture('suppliers'))
    end
  end

  describe '#show' do
    context '#when supplier_id is provided' do
      it 'renders supplier json' do
        get api_v1_supplier_url(@supplier.id), headers: { "Authorization": "Basic #{token}" }

        expect(JSON.parse(response.body)).to eq(api_json_fixture('supplier'))
      end
    end

    context '#when supplier_id does not exist' do
      let!(:supplier_id) { 0 }

      it 'returns status code 404' do
        get api_v1_supplier_url(supplier_id), headers: { "Authorization": "Basic #{token}" }
        expect(response).to have_http_status(:not_found)
        expect(response.body).to eq('{"error":"supplier-not-found"}')
      end
    end
  end
  
  context '#update' do
    let!(:supplier) { OpenStruct.new(id: 1, uuid: 'fbddc1d4-14bc-4236-98f9-5015b2da4bcb', name: 'company_three', contact_name: 'second supplier', email: 'second@gmail.com', telephone: '20202020', portal_url: 'example_3.url.com') }
    it 'update customer json' do
      put api_v1_supplier_url(@supplier.id), params: {
        supplier: {
          "name": supplier.name,
          "contact_name": supplier.contact_name,
          "email": supplier.email,
          "telephone": supplier.telephone,
          "portal_url": supplier.portal_url,
          "uuid": supplier.uuid
        }
      }, headers: { "Authorization": "Basic #{token}" }
      expect(JSON.parse(response.body)).to eq(api_json_fixture('create_supplier'))
    end
  end
end
