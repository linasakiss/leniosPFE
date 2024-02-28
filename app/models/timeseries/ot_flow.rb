module Timeseries
  class OtFlow < InfluxModel
    tags :id, :processed, :t

    measurements :v
    mondatory_attributes :id, :v, :t

    def name
      'ot_flow'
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
