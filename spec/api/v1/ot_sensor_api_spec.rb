require 'rails_helper'

describe '/api/v1/ot_sensor', type: :request do
  include SpecHelpers
  include ApiHelpers

  before do
    setup_account
    seed_app
    seed_machine
    seed_sensor(machine: @machine)
    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  let(:token) { @app.access_token }
  context '#create' do
    it 'post single point without id' do
      mock_influx_client
      params = {
        "values": [
          {
            "t": '1234567891',
            "v": 180
          }
        ]
      }
      post api_v1_create_ot_sensor_points_url, params: params, as: :json, headers: { "Authorization": "Basic #{token}" }
      expect(response.status).to eq(422)
      expect(JSON.parse(response.body)).to eq('errors' => ["Point with uuid = #{params[:uuid]} should have a machine id or a sensor_id"])
    end

    it 'post single point with all mondatory attributes' do
      mock_influx_client

      post api_v1_create_ot_sensor_points_url, params: {
        "values": [
          { "id": @sensor.reference, "t": '1234567891', "v": 180 }
        ]
      }, as: :json, headers: { "Authorization": "Basic #{token}" }

      expect(response.status).to eq(200)
      expect(response.body).to eq('true')
    end

    it 'post multipoints without id' do
      mock_influx_client

      params = {
        "values": [
          {
            "t": '1234567891',
            "v": 180
          },
          {
            "t": '1234567891',
            "v": 50
          }
        ]
      }
      post api_v1_create_ot_sensor_points_url, params: params, as: :json, headers: { "Authorization": "Basic #{token}" }

      expect(response.status).to eq(422)
      expect(JSON.parse(response.body)).to eq('errors' => ["Point with uuid = #{params[:values][0][:id]} should have a machine id or a sensor_id", "Point with uuid = #{params[:values][1][:id]} should have a machine id or a sensor_id"])
    end

    it 'post multipoints with all mondatory attributes' do
      mock_influx_client
      params = {
        "values": [
          {
            "id": @sensor.reference,
            "t": '1234567891',
            "v": 180
          },
          {
            "id": @sensor.reference,
            "t": '1234567891',
            "v": 180
          }
        ]
      }
      post api_v1_create_ot_sensor_points_url, params: params, as: :json, headers: { "Authorization": "Basic #{token}" }

      expect(response.status).to eq(200)
      expect(JSON.parse(response.body)).to eq(true)
    end
  end
end
