module Integrations
  module Odoo
    module Models
      class StockMoveLine < Base
        ATTRIBUTES = %w[id state product_id lot_id location_id product_uom_qty qty_done date create_date].freeze
        attr_accessor(*ATTRIBUTES)

        def self.object_name
          'stock.move.line'
        end

        def lot
          StockProductionLot.find(lot_id)
        end
      end
    end
  end
end
