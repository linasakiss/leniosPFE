require 'influxdb-client'

module Timeseries
  class InfluxModel
    include ActiveModel::Model

    attr_accessor :processed, :speed

    def initialize(company_subdomain)
      @company_subdomain = company_subdomain
      @org = ENV.fetch('INFLUXDB_ORGANIZATION') || 'Leanios'
      @host = ENV.fetch('INFLUXDB_HOST')
      @token = ENV.fetch('INFLUXDB_ADMIN_TOKEN')
      validate_client_db_params
      @client = InfluxDB2::Client.new(@host, @token,
                                      bucket: @company_subdomain,
                                      org: @org,
                                      precision: InfluxDB2::WritePrecision::SECOND, use_ssl: false)
    end

    def find_or_create_bucket
      api = InfluxDB2::API::Client.new(@client)
      return if api.create_buckets_api.get_buckets(name: @company_subdomain).buckets.any?

      organization = api.create_organizations_api.get_orgs.orgs.find { |org| org.name == @org }
      retention_rule = InfluxDB2::API::RetentionRule.new(type: 'expire', every_seconds: 0)
      request = InfluxDB2::API::PostBucketRequest.new(
        org_id: organization.id,
        name: @company_subdomain,
        retention_rules: [retention_rule]
      )

      api.create_buckets_api.post_buckets(request)
    end

    def name
      'sensor_data'
    end

    def valid?(data)
      return errors.add("Point with uuid = #{data['uuid']} should have a machine_id or a", 'sensor_id') if data[:machine_id].nil? && data[:sensor_id].nil? && data[:id].nil?

      self.class.non_optional_fields.each do |field|
        errors.add("Point with uuid = #{data['uuid']} should have a", field) if data[field.to_sym].blank?
      end
      if data[:timestamp] && !(data[:timestamp].is_a?(Integer) && data[:timestamp].to_s.length == 10)
        errors.add(:timestamp, 'is not valid, it should be in UNIX format (precision: seconds). exp: 1653319231')
      end

      errors.empty?
    end

    def formatted_data(data)
      {
        name: name,
        tags: { processed: 'false', speed: '0' }.merge(format_tags(data)),
        fields: format_measurements(data),
        time: data[:timestamp] || data[:t] || Time.zone.now.to_i
      }
    end

    def save_data(data, write_api)
      return unless data.is_a?(Array) ? data.each { |point| valid?(point) } : valid?(data)

      formatted_json_data = data.is_a?(Array) ? data.map { |point| formatted_data(point) } : formatted_data(data)
      write_api.write(data: formatted_json_data, bucket: @company_subdomain, org: @org) if errors.empty?
    end

    def create(json_data)
      write_api = @client.create_write_api
      if json_data.is_a?(Array)
        save_data(json_data, write_api)
      elsif json_data['_json'].is_a?(Array)
        json_data['_json'].each do |data|
          save_data(data, write_api)
        end
      else
        save_data(json_data, write_api)
      end

      errors.empty? ? true : false
    end

    def tag_names
      self.class.tag_names
    end

    def measurement_names
      self.class.measurement_names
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

    def format_tags(data)
      tag_names.each_with_object({}) do |tag_name, hash|
        hash[tag_name.to_sym] = data[tag_name.to_sym] if data[tag_name.to_sym]
      end
    end

    def format_measurements(data)
      measurement_names.each_with_object({}) do |measurement_name, hash|
        hash[measurement_name] = data[measurement_name.to_sym]&.to_f
      end
    end

    def where(params = {})
      if params[:since] && params[:till]
        since = params[:since].iso8601
        till = params[:till].iso8601

        query = "from(bucket: \"#{@company_subdomain}\")
          |> range(start: #{since}, stop: #{till})
          |> filter(fn: (r) => r[\"_measurement\"] == \"#{name}\")
          "
        params.delete(:since)
        params.delete(:till)
      else
        query = "from(bucket: \"#{@company_subdomain}\")
          |> range(start: -1mo)
          |> filter(fn: (r) => r[\"_measurement\"] == \"#{name}\")
          "
      end

      params.each do |key, value|
        query += "|> filter(fn: (r) => r[\"#{key}\"] == \"#{value}\")"
      end
      clean @client.create_query_api.query(query: query, org: @org)
    end

    def delete(uuid)
      @client.create_delete_api.delete(
        DateTime.rfc3339('2022-02-03T04:05:06+07:00'),
        DateTime.rfc3339('2200-03-03T04:05:06+07:00'), # Hi Future! we are Amine & Rached from the past (year 2022) this message is for the people in 2199. Please update the time range to exceed 2200 in order to make this code working for the coming years
        predicate: "\"_measurement\"=\"#{name}\" AND \"uuid\" = \"#{uuid}\""
      )
    end

    # new method for delete without uuid and using the standard opc-ua payload values: [:id, :v, :t]
    def delete_point(point)
      @client.create_delete_api.delete(
        DateTime.rfc3339('2022-02-03T04:05:06+07:00'),
        DateTime.rfc3339('2200-03-03T04:05:06+07:00'), # Hi Future! we are Amine & Rached from the past (year 2022) this message is for the people in 2199. Please update the time range to exceed 2200 in order to make this code working for the coming years
        predicate: "\"_measurement\"=\"#{name}\"  AND \"t\" = \"#{point['t']}\" AND \"id\" = \"#{point['id']}\""
      )
    end

    class << self
      attr_accessor :tag_names, :measurement_names, :non_optional_fields

      def attributes(*attrs)
        attrs.each do |name|
          define_method("#{name}=") do |val|
            @attributes[name] = val
          end

          define_method(name.to_s) do
            @attributes[name]
          end
        end
      end

      def measurements(*attrs)
        attributes(*attrs)
        self.measurement_names ||= []
        self.measurement_names += attrs.map(&:to_s)
      end

      def tags(*attrs)
        attributes(*attrs)
        self.tag_names ||= []
        self.tag_names += attrs.map(&:to_s)
      end

      def mondatory_attributes(*args)
        self.non_optional_fields ||= []
        self.non_optional_fields += args.map(&:to_s)
      end
    end

    private

    def clean(result)
      result.map do |_k, v|
        v.records&.map(&:values)
      end&.flatten
    end

    def validate_client_db_params
      params = { company_subdomain: @company_subdomain, organisation: @org, token: @token, host: @host }
      params.each do |key, value|
        if value.blank?
          errors.add(:base, "Influxdb #{key} must be present")
        end
      end
    end
  end
end
