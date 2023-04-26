module Integrations
  module Odoo
    module Models
      class Scrap < Base
        ATTRIBUTES = %w[id name product_id scrap_qty state production_id date_done lot_id location_id scrap_location_id].freeze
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
      end
    end
  end
end
