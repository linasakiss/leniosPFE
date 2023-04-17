module Integrations
  module Odoo
    module Models
      class Location < Base
        ATTRIBUTES = %w[id name scrap_location].freeze
        attr_accessor(*ATTRIBUTES)

        def self.object_name
          'stock.location'
        end
      end
    end
  end
end
