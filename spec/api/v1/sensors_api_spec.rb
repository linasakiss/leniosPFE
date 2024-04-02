require 'rails_helper'

describe '/api/v1/sensors', type: :request do
  include SpecHelpers
  include ApiHelpers

  before do
    setup_account
    seed_app
    seed_sensor
    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  let(:token) { @app.access_token }

  context '#index' do
    it 'renders sensors list json' do
      get api_v1_sensors_url, headers: { "Authorization": "Basic #{token}" }
      expect(JSON.parse(response.body)).to eq([api_json_fixture('sensors')])
    end
  end

  describe '#show' do
    let(:sensor_id) { @sensor.id }
    before { get api_v1_sensor_url(sensor_id), headers: { "Authorization": "Basic #{token}" } }
    context 'when sensor id exist' do
      it 'returns sensor json' do
        expect(JSON.parse(response.body)).to eq(api_json_fixture('sensor'))
        expect(response).to have_http_status(:ok)
      end
    end
  end

  context '#create' do
    let!(:sensor) { OpenStruct.new(id: 2, machine_id: 1, name: 'Menard Aloïs', reference: '4800b9a8-97df-48d7-b974-1268be6db97f', sensor_type: 'Sensor', type: 'Sensor') }

    it 'creates a sensor' do
      post api_v1_sensors_url, params: {
        sensor: {
          id: sensor.id,
          machine_id: sensor.machine_id,
          name: sensor.name,
          type: sensor.type,
          reference: sensor.reference,
          sensor_type: sensor.sensor_type
        }
      }, headers: { 'Authorization' => "Basic #{token}" }

      expect(JSON.parse(response.body)).to eq(api_json_fixture('create_sensor'))
    end
  end

  context '#update' do
    let!(:sensor) { OpenStruct.new(id: 1, machine_id: 1, name: 'Menard Aloïs', reference: '4800b9a8-97df-48d7-b974-1268be6db97f', sensor_type: 'Sensor', type: 'Sensor') }

    it 'updates a sensor' do
      put api_v1_sensor_url(@sensor.id), params: {
        sensor: {
          machine_id: sensor.machine_id,
          name: sensor.name,
          type: sensor.type,
          reference: sensor.reference,
          sensor_type: sensor.sensor_type
        }
      }, headers: { 'Authorization' => "Basic #{token}" }

      expect(JSON.parse(response.body)).to eq(api_json_fixture('create_sensor'))
      expect(response).to have_http_status(:success)
    end
  end
end
