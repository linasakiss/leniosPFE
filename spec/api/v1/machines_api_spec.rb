require 'rails_helper'

describe '/api/v1/machines', type: :request do
  include SpecHelpers
  include ApiHelpers

  before do
    setup_account
    seed_app
    seed_machines
    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  let(:token) { @app.access_token }

  context '#index' do
    it 'renders machine list json' do
      get api_v1_machines_url, headers: { "Authorization": "Basic #{token}" }
      expect(JSON.parse(response.body)).to eq(api_json_fixture('machines'))
    end
  end

  describe '#show' do
    let!(:machine_uuid) { @machine.uuid }

    context '#when machine_uuid does not exist' do
      let!(:machine_uuid) { 0 }

      it 'returns status code 404' do
        get api_v1_machine_url(machine_uuid), headers: { "Authorization": "Basic #{token}" }
        expect(response).to have_http_status(:not_found)
        expect(response.body).to eq('{"error":"machine-not-found"}')
      end
    end

    context '#when machine_uuid is provided' do
      it 'renders machine json' do
        get api_v1_machine_url(@machine.uuid), headers: { "Authorization": "Basic #{token}" }
        expect(JSON.parse(response.body)).to eq(api_json_fixture('machine'))
      end
    end

    context '#when machine_id is provided' do
      it 'renders machine json' do
        get api_v1_machine_url(@machine.id), headers: { "Authorization": "Basic #{token}" }
        expect(JSON.parse(response.body)).to eq(api_json_fixture('machine'))
      end
    end

    context '#when reference is provided' do
      it 'renders machine json' do
        get api_v1_machine_url(@machine.reference), headers: { "Authorization": "Basic #{token}" }
        expect(JSON.parse(response.body)).to eq(api_json_fixture('machine'))
      end
    end
  end

  context '#create' do
    let!(:machine_2) { OpenStruct.new(id: 2, uuid: '05c92e2c-e4f6-419f-a064-aabcb14d08aa', reference: 'aaa', name: 'machine a', description: 'machine a') }
    it 'create order json' do
      post api_v1_machines_url, params: {
        machine: {
          "id": machine_2.id,
          "uuid": machine_2.uuid,
          "reference": machine_2.reference,
          "name": machine_2.name,
          "description": machine_2.description,
          "workorders": []
        }
      }, headers: { "Authorization": "Basic #{token}" }
      expect(JSON.parse(response.body)).to eq(api_json_fixture('create_machine'))
    end
  end
end
