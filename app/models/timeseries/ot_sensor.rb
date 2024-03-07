module Timeseries
  class OtSensor < InfluxModel
    tags :id, :v

    measurements :v
    mondatory_attributes :id, :v

    def name
      'ot_sensor'
    end

    def where_production(production, params = {})
      where_data(production.date - production.duration.hours, production.date, params)
    end

    def where_data(since, till, params = {})
      query = "from(bucket: \"#{@company_subdomain}\")
      |> range(start: #{since.utc.iso8601}, stop: #{till.utc.iso8601})
      |> filter(fn: (r) => r[\"_measurement\"] == \"#{name}\")
      "
      params.each do |key, value|
        if value.is_a?(Array)
          value.each_with_index do |v, index|
            query += if index.zero?
                       " |> filter(fn: (r) => r[\"#{key}\"] == \"#{v}\""
                     else
                       " or r[\"#{key}\"] == \"#{v}\")"
                     end
          end
        else
          query += "|> filter(fn: (r) => r[\"#{key}\"] == \"#{value}\")"
        end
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
