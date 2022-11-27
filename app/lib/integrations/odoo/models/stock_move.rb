module Integrations
  module Odoo
    module Models
      class StockMove < Base
        ATTRIBUTES = %w[id state product_id product_uom location_id location_dest_id move_line_ids quantity_done].freeze
        attr_accessor(*ATTRIBUTES)

        def self.object_name
          'stock.move'
        end

        def move_lines
          StockMoveLine.where_ids(move_line_ids)
        end
      end
    end
  end
end
