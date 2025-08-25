require 'net/http'
require 'uri'
require 'json'
require 'ostruct'

module Integrations
  module Swiver
    class Client
      BASE_URL = 'https://server.swiver.io/open_api'.freeze

      def initialize(api_key)
        @api_key = api_key
      end

      def request(method, endpoint, params = {})
        raise 'API key is not set.' unless @api_key

        uri = URI("#{BASE_URL}#{endpoint}")
        uri.query = URI.encode_www_form(params) if method == :get && !params.empty?

        http = Net::HTTP.new(uri.host, uri.port)
        http.use_ssl = true

        request = case method
                  when :get then Net::HTTP::Get.new(uri)
                  when :post then Net::HTTP::Post.new(uri)
                  when :put then Net::HTTP::Put.new(uri)
                  else
                    raise ArgumentError, "Unsupported HTTP method #{method}"
                  end

        request['X-AUTH-TOKEN'] = @api_key
        request['Content-Type'] = 'application/json'
        request['Connection'] = 'keep-alive'
        request['Cache-Control'] = 'no-cache'
        request.body = params.to_json if %i[post put].include?(method)

        response = http.request(request)

        if response.is_a?(Net::HTTPSuccess)
          begin
            parsed_response = JSON.parse(response.body)
            parsed_response.is_a?(Array) ? parsed_response : parsed_response['rows'] || parsed_response
          rescue JSON::ParserError
            nil
          end
        elsif response.code == '400'
          begin
            JSON.parse(response.body)
          rescue JSON::ParserError
            nil
          end
        end
      end

      def self.all(api_key, filters = {})
        resource = new(api_key)
        response = resource.request(:get, self::ENDPOINT, filters)
        return [] unless response

        response.map { |item| new(api_key, item) }
      end

      def self.where(api_key = nil, conditions = {})
        all_results = api_key ? all(api_key) : self
        all_results.select { |item| conditions.all? { |k, v| item.send(k) == v } }
      end

      def self.find_by(api_key = nil, conditions = {})
        where(api_key, conditions).first
      end

      def self.find(api_key, id)
        resource = new(api_key)
        response = resource.request(:get, "#{self::ENDPOINT}#{id}")
        return nil unless response

        new(api_key, response)
      end

      def self.create(api_key, params)
        resource = new(api_key)
        response = resource.request(:post, "#{self::ENDPOINT}new", params)
        return response if response.is_a?(Hash) && response['errors']
        return nil unless response

        new(api_key, response)
      end

      def self.create_draft(api_key, params)
        resource = new(api_key)
        response = resource.request(:post, "#{self::ENDPOINT}draft", params)
        return nil unless response

        return response if response.is_a?(Hash) && response['errors']

        response
      end

      def self.update(api_key, id, params)
        resource = new(api_key)
        response = resource.request(:put, "#{self::ENDPOINT}#{id}", params)
        return response if response.is_a?(Hash) && response['errors']
        return nil unless response

        new(api_key, response)
      end

      def self.change_state(api_key, id, params)
        resource = new(api_key)
        response = resource.request(:put, "#{self::ENDPOINT}state/#{id}", params)
        return response if response.is_a?(Hash) && response['errors']
        return nil unless response

        new(api_key, response)
      end

      def self.find_or_create_by(api_key, params)
        instance = where(api_key, params)&.first
        return instance if instance

        created = create(api_key, params)
        created.is_a?(self) ? created : nil
      end
    end
  end
end
