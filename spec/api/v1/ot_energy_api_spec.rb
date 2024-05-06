require 'rails_helper'

describe '/api/v1/ot_energy', type: :request do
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
        "uuid": 'ew45qweqd2qkslq9',
        "name": 'air',
        "unit": 'bar',
        "value": 30
      }
      post api_v1_create_ot_energy_points_url, params: params, as: :json, headers: { "Authorization": "Basic #{token}" }

      expect(response.status).to eq(422)
      expect(JSON.parse(response.body)).to eq('errors' => ["Point with uuid = #{params[:uuid]} should have a machine id or a sensor_id"])
    end

    it 'post single point without one of the mondatory attributes' do
      mock_influx_client
      params = {
        "uuid": 'ew45qweqd2qkslq9',
        "name": 'air',
        "sensor_id": 13,
        "value": 30
      }
      post api_v1_create_ot_energy_points_url, params: params, as: :json, headers: { "Authorization": "Basic #{token}" }

      expect(response.status).to eq(422)
      expect(JSON.parse(response.body)).to eq('errors' => ["Point with uuid = #{params[:uuid]} should have a unit"])
    end

    it 'post single point with all mondatory attributes & machine_id' do
      seed_machine
      mock_influx_client

      post api_v1_create_ot_energy_points_url, params: {
        "uuid": 'ks8dowq6adw4qsc',
        "name": 'air',
        "machine_id": @machine.id,
        "unit": 'bar',
        "value": 30
      }, as: :json, headers: { "Authorization": "Basic #{token}" }

      expect(response.status).to eq(200)
      expect(response.body).to eq('true')
    end

    it 'post single point with all mondatory attributes & sensor_id' do
      mock_influx_client

      post api_v1_create_ot_energy_points_url, params: {
        "uuid": 'ks8dowq6adw4qsc',
        "name": 'air',
        "sensor_id": 1,
        "unit": 'bar',
        "value": 30
      }, as: :json, headers: { "Authorization": "Basic #{token}" }

      expect(response.status).to eq(200)
      expect(response.body).to eq('true')
    end

    it 'post multipoints without machine_id & sensor_id' do
      mock_influx_client

      params = [
        {
          "uuid": 'df56w3dsa2ssa',
          "name": 'air',
          "unit": 'bar',
          "value": 33,
          "timestamp": 1664884990
        },
        {
          "uuid": 'tre8ws2he6qw',
          "name": 'air',
          "unit": 'bar',
          "value": 50,
          "timestamp": 1664885200
        }
      ]
      post api_v1_create_ot_energy_points_url, params: params, as: :json, headers: { "Authorization": "Basic #{token}" }

      expect(response.status).to eq(422)
      expect(JSON.parse(response.body)).to eq('errors' => ["Point with uuid = #{params[0][:uuid]} should have a machine id or a sensor_id", "Point with uuid = #{params[1][:uuid]} should have a machine id or a sensor_id"])
    end

    it 'post multipoints without one of the mondatory attributes' do
      seed_machine
      mock_influx_client

      params = [
        {
          "uuid": 'd4oslalmx5w3q6',
          "name": 'air',
          "machine_id": 1,
          "unit": 'bar',
          "value": 33,
          "timestamp": 1664883990
        },
        {
          "uuid": 'ma2el6q3tza',
          "name": 'air',
          "machine_id": 1,
          "unit": 'bar',
          "timestamp": 1664884032
        }
      ]
      post api_v1_create_ot_energy_points_url, params: params, as: :json, headers: { "Authorization": "Basic #{token}" }

      expect(response.status).to eq(422)
      expect(JSON.parse(response.body)).to eq('errors' => ["Point with uuid = #{params[1][:uuid]} should have a value"])
    end

    it 'post multipoints with all mondatory attributes & machine_id' do
      seed_machine
      mock_influx_client

      params = [
        {
          "uuid": 'df56w3dsa2ssa',
          "name": 'air',
          "machine_id": 1,
          "unit": 'bar',
          "value": 33,
          "timestamp": 1664884990
        },
        {
          "uuid": 'tre8ws2he6qw',
          "name": 'air',
          "machine_id": 1,
          "unit": 'bar',
          "value": 50,
          "timestamp": 1664885200
        }
      ]
      post api_v1_create_ot_energy_points_url, params: params, as: :json, headers: { "Authorization": "Basic #{token}" }

      expect(response.status).to eq(200)
      expect(JSON.parse(response.body)).to eq(true)
    end

    it 'post multipoints with all mondatory attributes & sensor_id' do
      mock_influx_client

      params = [
        {
          "uuid": 'df56w3dsa2ssa',
          "name": 'air',
          "sensor_id": 53,
          "unit": 'bar',
          "value": 33,
          "timestamp": 1664884990
        },
        {
          "uuid": 'tre8ws2he6qw',
          "name": 'air',
          "sensor_id": 53,
          "unit": 'bar',
          "value": 50,
          "timestamp": 1664885200
        }
      ]
      post api_v1_create_ot_energy_points_url, params: params, as: :json, headers: { "Authorization": "Basic #{token}" }

      expect(response.status).to eq(200)
      expect(JSON.parse(response.body)).to eq(true)
    end
  end
end
