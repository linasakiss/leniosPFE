module Integrations
  module Odoo
    module Models
      class Module < Base
        ATTRIBUTES = %w[id name state].freeze
        attr_accessor(*ATTRIBUTES)

        def initialize(params = {}, integration = nil)
          @integration = integration
          super(params)
        end

        def object_name
          'ir.module.module'
        end
      end
    end
  end
end
