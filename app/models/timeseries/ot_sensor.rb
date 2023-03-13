module Timeseries
  class OtSensor < InfluxModel
    tags :uuid, :machine_id, :sensor_name

    measurements :sensor_value
    mondatory_attributes :uuid, :machine_id, :sensor_name, :sensor_value

    def name
      'ot_sensor'
    end

    def where_production(production, _params = {})
      where_data(production.date - production.duration.hours, production.date)
    end

    def where_data(since, till, params = {})
      query = "from(bucket: \"#{@company_subdomain}\")
      |> range(start: #{since.utc.iso8601}, stop: #{till.utc.iso8601})
      |> filter(fn: (r) => r[\"_measurement\"] == \"#{name}\")
      "
      params.each do |key, value|
        query += "|> filter(fn: (r) => r[\"#{key}\"] == \"#{value}\")"
      end

      begin
        clean @client.create_query_api.query(query: query, org: @org)
      rescue InfluxDB2::InfluxError => e
        Rails.logger.debug "Rescued: #{e.inspect}"
        nil
      end
    end
  end
end
