require 'rails_helper'

describe '/api/v1/ot_counter', type: :request do
  include SpecHelpers
  include ApiHelpers

  before do
    setup_account
    seed_app

    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  let(:token) { @app.access_token }
  context '#create' do
    it 'post point  with all mondatory attributes' do
      mock_influx_client

      post api_v1_create_ot_counter_points_url, params: {
        "uuid": 's5a8saaadcdde41fdkqlw5',
        "counter_type": 'good_parts',
        "machine_id": 5,
        "count": 100
      }, as: :json, headers: { "Authorization": "Basic #{token}" }

      expect(response.status).to eq(200)
      expect(response.body).to eq('true')
    end

    it 'post point without one of the mondatory attributes' do
      mock_influx_client
      params = {
        "uuid": 'pq8m1c2sal8ad3ad7',
        "machine_id": 5,
        "count": 114
      }
      post api_v1_create_ot_counter_points_url, params: params, as: :json, headers: { "Authorization": "Basic #{token}" }

      expect(response.status).to eq(422)
      expect(JSON.parse(response.body)).to eq('errors' => ["Point with uuid = #{params[:uuid]} should have a counter_type"])
    end

    it 'post multipoints without mondatory attributes' do
      mock_influx_client

      params = [
        {
          "uuid": 'd4oslalmx8as6p5w3q6',
          "counter_type": 'good_parts',
          "count": 210,
          "timestamp": 1665402378
        },
        {
          "uuid": 'ma2el6a8h6d7q3tza',
          "machine_id": 5,
          "count": 212,
          "timestamp": 1665402578
        }
      ]
      post api_v1_create_ot_counter_points_url, params: params, as: :json, headers: { "Authorization": "Basic #{token}" }

      expect(response.status).to eq(422)
      expect(JSON.parse(response.body)).to eq('errors' => ["Point with uuid = #{params[0][:uuid]} should have a machine_id", "Point with uuid = #{params[1][:uuid]} should have a counter_type"])
    end

    it 'post multipoints with all mondatory attributes' do
      mock_influx_client

      params = [
        {
          "uuid": 's5a8saaadcd4de4a1fdkqlw5',
          "counter_type": 'good_parts',
          "machine_id": 5,
          "count": 10,
          "timestamp": 1665402600
        },
        {
          "uuid": 'tre8w8dsa6as3s2he6qw',
          "counter_type": 'good_parts',
          "machine_id": 5,
          "count": 12,
          "timestamp": 1664885720
        },
        {
          "uuid": 'is8ew2wjs5wj7e3ew7a',
          "counter_type": 'good_parts',
          "machine_id": 5,
          "count": 18,
          "timestamp": 1664885900
        }
      ]
      post api_v1_create_ot_counter_points_url, params: params, as: :json, headers: { "Authorization": "Basic #{token}" }

      expect(response.status).to eq(200)
      expect(JSON.parse(response.body)).to eq(true)
    end
  end
end
