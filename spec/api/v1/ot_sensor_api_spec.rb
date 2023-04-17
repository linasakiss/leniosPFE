require 'rails_helper'

describe '/api/v1/ot_sensor', type: :request do
  include SpecHelpers
  include ApiHelpers

  before do
    setup_account
    seed_app

    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  let(:token) { @app.access_token }
  context '#create' do
    it 'post single point without machine_id & sensor_id' do
      mock_influx_client
      params = {
        "uuid": 'lmdscnjdpnsj8sj',
        "sensor_name": 'temperature',
        "sensor_value": 180
      }
      post api_v1_create_ot_sensor_points_url, params: params, as: :json, headers: { "Authorization": "Basic #{token}" }

      expect(response.status).to eq(422)
      expect(JSON.parse(response.body)).to eq('errors' => ["Point with uuid = #{params[:uuid]} should have a machine id or a sensor_id"])
    end

    it 'post single point with all mondatory attributes & machine_id' do
      mock_influx_client

      post api_v1_create_ot_sensor_points_url, params: {
        "uuid": 'lmdscnjdpnsj8sj',
        "sensor_name": 'temperature',
        "machine_id": 1,
        "sensor_value": 180
      }, as: :json, headers: { "Authorization": "Basic #{token}" }

      expect(response.status).to eq(200)
      expect(response.body).to eq('true')
    end

    it 'post single point with all mondatory attributes & sensor_id' do
      mock_influx_client

      post api_v1_create_ot_sensor_points_url, params: {
        "uuid": 'lmdscnjdpnsj8sj',
        "sensor_name": 'temperature',
        "sensor_id": 1,
        "sensor_value": 180
      }, as: :json, headers: { "Authorization": "Basic #{token}" }

      expect(response.status).to eq(200)
      expect(response.body).to eq('true')
    end

    it 'post single point without one of the mondatory attributes' do
      mock_influx_client
      params = {
        "uuid": 'k8dkde2op6eww4as1',
        "machine_id": 1,
        "sensor_value": 165.2
      }
      post api_v1_create_ot_sensor_points_url, params: params, as: :json, headers: { "Authorization": "Basic #{token}" }

      expect(response.status).to eq(422)
      expect(JSON.parse(response.body)).to eq('errors' => ["Point with uuid = #{params[:uuid]} should have a sensor_name"])
    end

    it 'post multipoints without machine_id and sensor_id' do
      mock_influx_client

      params = [
        {
          "uuid": 's5a8saaadcd4de4a1fdkqlw5',
          "sensor_name": 'hummidity',
          "sensor_value": 180,
          "timestamp": 1665402600
        },
        {
          "uuid": 'tre8w8dsa6as3s2he6qw',
          "sensor_name": 'hummidity',
          "sensor_value": 178.2,
          "timestamp": 1664885720
        }
      ]
      post api_v1_create_ot_counter_points_url, params: params, as: :json, headers: { "Authorization": "Basic #{token}" }

      expect(response.status).to eq(422)
      expect(JSON.parse(response.body)).to eq('errors' => ["Point with uuid = #{params[0][:uuid]} should have a machine id or a sensor_id", "Point with uuid = #{params[1][:uuid]} should have a machine id or a sensor_id"])
    end

    it 'post multipoints without one of the mondatory attributes' do
      mock_influx_client

      params = [
        {
          "uuid": 'omys1cynjdpnsj8sj',
          "machine_id": 6,
          "sensor_value": 110,
          "timestamp": 1665402378
        },
        {
          "uuid": 'ma2el6a8h6d7q3tza',
          "sensor_name": 'pression',
          "sensor_id": 1,
          "timestamp": 1665402578
        }
      ]
      post api_v1_create_ot_sensor_points_url, params: params, as: :json, headers: { "Authorization": "Basic #{token}" }

      expect(response.status).to eq(422)
      expect(JSON.parse(response.body)).to eq('errors' => ["Point with uuid = #{params[0][:uuid]} should have a sensor_name", "Point with uuid = #{params[1][:uuid]} should have a sensor_value"])
    end

    it 'post multipoints with all mondatory attributes & machine_id' do
      mock_influx_client

      params = [
        {
          "uuid": 's5a8saaadcd4de4a1fdkqlw5',
          "sensor_name": 'hummidity',
          "machine_id": 1,
          "sensor_value": 180,
          "timestamp": 1665402600
        },
        {
          "uuid": 'tre8w8dsa6as3s2he6qw',
          "sensor_name": 'hummidity',
          "machine_id": 1,
          "sensor_value": 178.2,
          "timestamp": 1664885720
        }
      ]
      post api_v1_create_ot_sensor_points_url, params: params, as: :json, headers: { "Authorization": "Basic #{token}" }

      expect(response.status).to eq(200)
      expect(JSON.parse(response.body)).to eq(true)
    end

    it 'post multipoints with all mondatory attributes & sensor_id' do
      mock_influx_client

      params = [
        {
          "uuid": 's5a8saaadcd4de4a1fdkqlw5',
          "sensor_name": 'hummidity',
          "sensor_id": 1,
          "sensor_value": 180,
          "timestamp": 1665402600
        },
        {
          "uuid": 'tre8w8dsa6as3s2he6qw',
          "sensor_name": 'hummidity',
          "sensor_id": 1,
          "sensor_value": 178.2,
          "timestamp": 1664885720
        }
      ]
      post api_v1_create_ot_sensor_points_url, params: params, as: :json, headers: { "Authorization": "Basic #{token}" }

      expect(response.status).to eq(200)
      expect(JSON.parse(response.body)).to eq(true)
    end
  end
end
