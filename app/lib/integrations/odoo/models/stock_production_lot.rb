module Integrations
  module Odoo
    module Models
      class StockProductionLot < Base
        ATTRIBUTES = %w[id name product_id product_qty].freeze
        attr_accessor(*ATTRIBUTES)

        def self.object_name
          'stock.production.lot'
        end
      end
    end
  end
end
