module Integrations
  module Odoo
    module Models
      # Bill of Material | in leanios we call it product struture or Nomenclature
      class BomLine < Base
        ATTRIBUTES = %w[id product_id product_qty].freeze
        attr_accessor(*ATTRIBUTES)

        def self.object_name
          'mrp.bom.line'
        end
      end
    end
  end
end
