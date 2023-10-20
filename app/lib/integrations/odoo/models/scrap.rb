module Integrations
  module Odoo
    module Models
      class Scrap < Base
        ATTRIBUTES = %w[id name product_id scrap_qty state production_id date_done lot_id location_id scrap_location_id leanios_name].freeze
        attr_accessor(*ATTRIBUTES)

        def lot
          return if stock_move&.move_lines&.first&.lot_id.blank?

          StockProductionLot.find(stock_move.move_lines.first.lot_id[0])
        end

        def stock_move
          mo = Integrations::Odoo::Models::ManufacturingOrder.find(production_id[0])
          mo.move_raws.find { |move_raw| move_raw.product_id[0] == product_id[0] }
        end

        def self.object_name
          'stock.scrap'
        end

        def create_stock_move
          request(http_method: :post,
                  endpoint: '/declare/scrap',
                  params: { 'db': client.db, 'params': { 'id': id } }.to_json)
        end

        private

        def api_client
          Faraday.new(url: client.url) do |req|
            req.request :url_encoded
            req.headers['Content-Type'] = 'application/json'
            req.adapter Faraday.default_adapter
          end
        end

        def request(http_method:, endpoint:, params: {})
          response = api_client.public_send(http_method, endpoint, params)
          return false unless response.status == 200

          Oj.load response.body
        end
      end
    end
  end
end
