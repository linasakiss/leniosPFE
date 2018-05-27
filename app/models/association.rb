class Association < ApplicationRecord
    belongs_to :component, foreign_key: 'component_id', class_name: 'Product', inverse_of: 'component_associations'
    belongs_to :final_product, foreign_key: 'final_product_id', class_name: 'Product', inverse_of: 'final_product_associations'

    validates :component_id, uniqueness: { scope: :final_product_id }
    validates :proportion, presence: true
    validates :proportion, numericality: { greater_than: 0 }
end
