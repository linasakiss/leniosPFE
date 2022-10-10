module Integrations
  module Odoo
    module Models
      class Client < Base
        ATTRIBUTES = %w[id name phone email].freeze
        attr_accessor(*ATTRIBUTES)

        def self.object_name
          'res.partner'
        end
      end
    end
  end
end
