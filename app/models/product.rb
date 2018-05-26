class Product < ApplicationRecord
    has_many :components, through: :component_associations, source: :final_product
    has_many :component_associations, foreign_key: 'component_id', class_name: 'Association', dependent: :destroy, inverse_of: 'component'

    has_many :final_products, through: :final_product_associations, source: :component
    has_many :final_product_associations, foreign_key: 'final_product_id', class_name: 'Association', dependent: :destroy, inverse_of: 'final_product'
end
