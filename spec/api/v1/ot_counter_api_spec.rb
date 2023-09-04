require 'rails_helper'

describe '/api/v1/ot_counter', type: :request do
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
    it 'post single point without machine_id & sensor_id' do
      mock_influx_client

      params = {
        "uuid": 'jksqlqslqlmsmsqml',
        "counter_type": 'good_parts',
        "count": 100
      }
      post api_v1_create_ot_counter_points_url, params: params, as: :json, headers: { "Authorization": "Basic #{token}" }

      expect(response.status).to eq(422)
      expect(JSON.parse(response.body)).to eq('errors' => ["Point with uuid = #{params[:uuid]} should have a machine id or a sensor_id"])
    end

    it 'post single point with all mondatory attributes & machine_id' do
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

    it 'post single point with all mondatory attributes & sensor_id' do
      mock_influx_client

      post api_v1_create_ot_counter_points_url, params: {
        "uuid": 's5a8saaadcdde41fdkqlw5',
        "counter_type": 'good_parts',
        "sensor_id": 5,
        "count": 100
      }, as: :json, headers: { "Authorization": "Basic #{token}" }

      expect(response.status).to eq(200)
      expect(response.body).to eq('true')
    end

    it 'post single point without one of the mondatory attributes' do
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

    it 'post multipoints without machine_id & sensor_id' do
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
          "count": 212,
          "timestamp": 1665402578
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
          "uuid": 'd4oslalmx8as6p5w3q6',
          "counter_type": 'good_parts',
          "sensor_id": 5,
          "timestamp": 1665402378
        },
        {
          "uuid": 'ma2el6a8h6d7q3tza',
          "sensor_id": 5,
          "count": 212,
          "timestamp": 1665402578
        }
      ]
      post api_v1_create_ot_counter_points_url, params: params, as: :json, headers: { "Authorization": "Basic #{token}" }

      expect(response.status).to eq(422)
      expect(JSON.parse(response.body)).to eq('errors' => ["Point with uuid = #{params[0][:uuid]} should have a count", "Point with uuid = #{params[1][:uuid]} should have a counter_type"])
    end

    it 'post multipoints with all mondatory attributes & machine_id' do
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

    it 'post multipoints with all mondatory attributes & sensor_id' do
      mock_influx_client

      params = [
        {
          "uuid": 'd4oslalmx8as6p5w3q6',
          "counter_type": 'good_parts',
          "sensor_id": 12,
          "count": 210,
          "timestamp": 1665402378
        },
        {
          "uuid": 'ma2el6a8h6d7q3tza',
          "counter_type": 'good_parts',
          "sensor_id": 12,
          "count": 212,
          "timestamp": 1665402578
        }
      ]
      post api_v1_create_ot_counter_points_url, params: params, as: :json, headers: { "Authorization": "Basic #{token}" }

      expect(response.status).to eq(200)
      expect(JSON.parse(response.body)).to eq(true)
    end

    # if last production nill && last downtime nill {good_parts}

    it 'Creates a new production with quantity equals to the sensor difference value (good_parts)' do
      mock_influx_client

      params = [
        {
          "uuid": 'd4oslalmx8as6p5w3q6',
          "counter_type": 'good_parts',
          "machine_id": @machine.id,
          "sensor_id": @sensor.id,
          "count": 0,
          "timestamp": 1665402378
        },
        {
          "uuid": 'ma2el6a8h6d7q3tza',
          "counter_type": 'good_parts',
          "machine_id": @machine.id,
          "sensor_id": @sensor.id,
          "count": 5,
          "timestamp": 1665402578
        }
      ]
      mock_influx_client(convert_influx_point_format(params))
      post api_v1_create_ot_counter_points_url, params: params, as: :json, headers: { "Authorization": "Basic #{token}" }
      ot_count_client = ::OT::ProcessOtCounter.new(@current_company.subdomain, @machine.id)
      ot_count_client.call if @machine.connected == true
      Apartment::Tenant.switch!(@current_company.subdomain)
      duration = (params[1][:timestamp] - params[0][:timestamp]).to_f / 3600
      expect(Production.last.quantity).to eq(5)
      expect(Production.count).to eq(1)
      expect(Production.last.duration).to eq(duration)
      expect(ot_count_client.data.first['processed']).to eq(true)
      expect(ot_count_client.data.last['processed']).to eq(true)
    end

    # if last production nill && last downtime nill {bad parts}
    it 'Creates a new production with quantity equals to the sensor difference value (bad_parts)' do
      params = [
        {
          "uuid": 'd4oslalmx8as6p5w3q6',
          "counter_type": 'bad_parts',
          "machine_id": @machine.id,
          "sensor_id": @sensor.id,
          "count": 0,
          "timestamp": 1665402378
        },
        {
          "uuid": 'ma2el6a8h6d7q3tza',
          "counter_type": 'bad_parts',
          "machine_id": @machine.id,
          "sensor_id": @sensor.id,
          "count": 8,
          "timestamp": 1665402578
        }
      ]

      mock_influx_client(convert_influx_point_format(params))
      post api_v1_create_ot_counter_points_url, params: params, as: :json, headers: { "Authorization": "Basic #{token}" }
      ot_count_client = ::OT::ProcessOtCounter.new(@current_company.subdomain, @machine.id)
      ot_count_client.call if @machine.connected == true
      Apartment::Tenant.switch!(@current_company.subdomain)
      last_production = Production.last
      duration = (params[1][:timestamp] - params[0][:timestamp]).to_f / 3600
      expect(last_production.defective_quantity).to eq(8)
      expect(Production.count).to eq(1)
      expect(Production.last.duration).to eq(duration)
      expect(ot_count_client.data.first['processed']).to eq(true)
      expect(ot_count_client.data.last['processed']).to eq(true)
    end

    # if last record if a production case good_parts
    it 'adds the new count value to the old one (good_parts)' do
      Apartment::Tenant.switch!(@current_company.subdomain)
      Production.create(date: Time.zone.at(1665402778).to_datetime, quantity: 5, duration: 0.001, machine_id: @machine.id, status: :open, good_parts_last_counter_value: 5)
      params = [
        {
          "uuid": 'ma2el6a8h6d7q3tza',
          "counter_type": 'good_parts',
          "machine_id": @machine.id,
          "sensor_id": @sensor.id,
          "count": 23,
          "timestamp": 1665402878
        },
        {
          "uuid": 'ma2el6a8h6d7q3tza',
          "counter_type": 'good_parts',
          "machine_id": @machine.id,
          "sensor_id": @sensor.id,
          "count": 28,
          "timestamp": 1665402978
        },
        {
          "uuid": 'ma2el6a8h6d7q3tza',
          "counter_type": 'good_parts',
          "machine_id": @machine.id,
          "sensor_id": @sensor.id,
          "count": 31,
          "timestamp": 1665402988
        }
      ]

      mock_influx_client(convert_influx_point_format(params))
      post api_v1_create_ot_counter_points_url, params: params, as: :json, headers: { "Authorization": "Basic #{token}" }
      ot_count_client = ::OT::ProcessOtCounter.new(@current_company.subdomain, @machine.id)
      ot_count_client.call if @machine.connected == true
      Apartment::Tenant.switch!(@current_company.subdomain)
      last_production = Production.last
      expect(last_production.quantity).to eq(31)
      expect(ot_count_client.data[0]['processed']).to eq(true)
      expect(ot_count_client.data[1]['processed']).to eq(true)
      expect(ot_count_client.data[2]['processed']).to eq(true)
    end

    # if last record if a production case bad_parts

    it 'adds the new count value to the old one bad_parts (same sensor id)' do
      seed_sensors(sensor_value: 5, machine_id: @machine.id)
      Apartment::Tenant.switch!(@current_company.subdomain)
      production_timestamp = 1665402778
      last_production = Production.create(date: Time.zone.at(production_timestamp).to_datetime, quantity: 0, defective_quantity: 5, duration: 0.001, machine_id: @machine.id, status: :open, bad_parts_last_counter_value: 5)
      params = [
        {
          "uuid": 'ma2el6a8h6d7q3tza',
          "counter_type": 'bad_parts',
          "machine_id": @machine.id,
          "sensor_id": @sensor.id,
          "count": 23,
          "timestamp": 1665402878
        },
        {
          "uuid": 'ma2el6a8h6d7q3tza',
          "counter_type": 'bad_parts',
          "machine_id": @machine.id,
          "sensor_id": @sensor.id,
          "count": 25,
          "timestamp": 1665402978
        },
        {
          "uuid": 'ma2el6a8h6d7q3tza',
          "counter_type": 'bad_parts',
          "machine_id": @machine.id,
          "sensor_id": @sensor.id,
          "count": 28,
          "timestamp": 1665402988
        }
      ]

      mock_influx_client(convert_influx_point_format(params))
      post api_v1_create_ot_counter_points_url, params: params, as: :json, headers: { "Authorization": "Basic #{token}" }
      ot_count_client = ::OT::ProcessOtCounter.new(@current_company.subdomain, @machine.id)
      ot_count_client.call if @machine.connected == true
      duration = (params[2][:timestamp] - production_timestamp) / 3600 + last_production.duration
      last_production = Production.last
      expect(last_production.defective_quantity).to eq(28)
      expect(@sensor.reload.sensor_value).to eq(28)
      expect(Production.last.duration).to eq(duration)
      expect(ot_count_client.data[0]['processed']).to eq(true)
      expect(ot_count_client.data[1]['processed']).to eq(true)
      expect(ot_count_client.data[2]['processed']).to eq(true)
    end

    it 'adds the new count value to the old one bad_parts (different sensor ids)' do
      seed_sensors(machine_id: @machine.id)
      Apartment::Tenant.switch!(@current_company.subdomain)
      @sensor.update(sensor_value: 5)
      Production.create(date: Time.zone.at(1665402778).to_datetime, quantity: 0, defective_quantity: 5, duration: 0.001, machine_id: @machine.id, status: :open, bad_parts_last_counter_value: 5)
      params = [
        {
          "uuid": 'ma2el6a8h6d7q3tza',
          "counter_type": 'bad_parts',
          "machine_id": @machine.id,
          "sensor_id": @sensor1.id,
          "count": 23,
          "timestamp": 1665402878
        },
        {
          "uuid": 'ma2elgffgfgfgf6a8h6d7q3tza',
          "counter_type": 'bad_parts',
          "machine_id": @machine.id,
          "sensor_id": @sensor.id,
          "count": 18,
          "timestamp": 1665402890
        },
        {
          "uuid": 'ma2elgffgfgfgf6a8h6d7q3tza',
          "counter_type": 'bad_parts',
          "machine_id": @machine.id,
          "sensor_id": @sensor.id,
          "count": 26,
          "timestamp": 1665402990
        },
        {
          "uuid": 'ma2elgffgfgfgf6a8h6d7q3tza',
          "counter_type": 'bad_parts',
          "machine_id": @machine.id,
          "sensor_id": @sensor1.id,
          "count": 26,
          "timestamp": 1665402999
        }
      ]

      mock_influx_client(convert_influx_point_format(params))
      post api_v1_create_ot_counter_points_url, params: params, as: :json, headers: { "Authorization": "Basic #{token}" }
      ot_count_client = ::OT::ProcessOtCounter.new(@current_company.subdomain, @machine.id)
      ot_count_client.call if @machine.connected == true
      Apartment::Tenant.switch!(@current_company.subdomain)
      last_production = Production.last
      expect(last_production.defective_quantity).to eq(52)
      expect(@sensor1.reload.sensor_value).to eq(26)
      expect(@sensor.reload.sensor_value).to eq(26)
      expect(ot_count_client.data[0]['processed']).to eq(true)
      expect(ot_count_client.data[1]['processed']).to eq(true)
      expect(ot_count_client.data[2]['processed']).to eq(true)
      expect(ot_count_client.data[3]['processed']).to eq(true)
    end

    # Sending data after the treshhold exceeded
    it 'Creates a new production and a downtime when the treshold is exceeded' do
      seed_machine(downtime_threshold: 1)
      Apartment::Tenant.switch!(@current_company.subdomain)
      production_timestamp = 1665402778
      Production.create(date: Time.zone.at(production_timestamp).to_datetime, quantity: 5, duration: 0.001, machine_id: @machine.id, status: :open, good_parts_last_counter_value: 5)
      params = [
        {
          "uuid": 'ma2el6a8h6d7q3tza',
          "counter_type": 'good_parts',
          "machine_id": @machine.id,
          "sensor_id": @sensor.id,
          "count": 23,
          "timestamp": 1665402878
        }
      ]

      mock_influx_client(convert_influx_point_format(params))
      post api_v1_create_ot_counter_points_url, params: params, as: :json, headers: { "Authorization": "Basic #{token}" }
      ot_count_client = ::OT::ProcessOtCounter.new(@current_company.subdomain, @machine.id)
      ot_count_client.call if @machine.connected == true
      Apartment::Tenant.switch!(@current_company.subdomain)
      duration = (params[0][:timestamp] - production_timestamp).to_f / 3600
      expect(Production.last.quantity).to eq(18)
      expect(Downtime.count).to eq(1)
      expect(Downtime.last.duration).to eq(duration)
      expect(ot_count_client.data[0]['processed']).to eq(true)
    end

    it 'Testing with different sensor ids many times' do
      seed_sensors(machine_id: @machine.id)
      Apartment::Tenant.switch!(@current_company.subdomain)
      @sensor.update(sensor_value: 5)
      Production.create(date: Time.zone.at(1665402778).to_datetime, quantity: 0, defective_quantity: 5, duration: 0.001, machine_id: @machine.id, status: :open, bad_parts_last_counter_value: 5)
      params = [
        {
          "uuid": 'ma2el6a8h6d7q3tza',
          "counter_type": 'bad_parts',
          "machine_id": @machine.id,
          "sensor_id": @sensor1.id,
          "count": 23,
          "timestamp": 1665402878
        },
        {
          "uuid": 'ma2elgffgfgfgf6a8h6d7q3tza',
          "counter_type": 'bad_parts',
          "machine_id": @machine.id,
          "sensor_id": @sensor.id,
          "count": 18,
          "timestamp": 1665402890
        },
        {
          "uuid": 'ma2elgffgfsddsdsdgfgf6a8h6d7q3tza',
          "counter_type": 'bad_parts',
          "machine_id": @machine.id,
          "sensor_id": @sensor1.id,
          "count": 25,
          "timestamp": 1665402895
        },
        {
          "uuid": 'ma2elgffgfgfgf6a8h6d7q3tza',
          "counter_type": 'bad_parts',
          "machine_id": @machine.id,
          "sensor_id": @sensor.id,
          "count": 26,
          "timestamp": 1665402899
        }
      ]

      mock_influx_client(convert_influx_point_format(params))
      post api_v1_create_ot_counter_points_url, params: params, as: :json, headers: { "Authorization": "Basic #{token}" }
      ot_count_client = ::OT::ProcessOtCounter.new(@current_company.subdomain, @machine.id)
      ot_count_client.call if @machine.connected == true
      Apartment::Tenant.switch!(@current_company.subdomain)
      last_production = Production.last
      expect(last_production.defective_quantity).to eq(51)
      expect(@sensor1.reload.sensor_value).to eq(25)
      expect(@sensor.reload.sensor_value).to eq(26)
      expect(ot_count_client.data[0]['processed']).to eq(true)
      expect(ot_count_client.data[1]['processed']).to eq(true)
      expect(ot_count_client.data[2]['processed']).to eq(true)
      expect(ot_count_client.data[3]['processed']).to eq(true)
    end
  end
end
