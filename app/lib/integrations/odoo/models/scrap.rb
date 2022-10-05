module Integrations
  module Odoo
    module Models
      class Scrap < Base
        ATTRIBUTES = %w[id name product_id scrap_qty state].freeze
        attr_accessor(*ATTRIBUTES)

        def self.object_name
          'stock.scrap'
        end
      end
    end
  end
end
