module Timeseries
  class OtEnergy < InfluxModel
    tags :uuid, :machine_id, :name, :unit

    measurements :value
    mondatory_attributes :uuid, :machine_id, :value, :name, :unit

    def name
      'ot_energy'
    end

    def where_consommation(date_since, date_till, params = {})
      query = "from(bucket: \"#{@company_subdomain}\")
               |> range(start: #{date_since.utc.iso8601}, stop: #{date_till.utc.iso8601})
               |> filter(fn: (r) => r[\"_measurement\"] == \"#{name}\")"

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
