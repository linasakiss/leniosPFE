class Association < ApplicationRecord
    belongs_to :component, foreign_key: 'component_id', class_name: 'Product', inverse_of: 'component_associations'
    belongs_to :final_product, foreign_key: 'final_product_id', class_name: 'Product', inverse_of: 'final_product_associations'

    validates :component_id, uniqueness: { scope: :final_product_id }
    validates :proportion, presence: true
    validates :proportion, numericality: { greater_than: 0 }

    after_create :update_type

    before_destroy :check_and_update_type

    def update_type
        component.update(is_component: true)
        final_product.update(is_final_product: true)
    end

    def check_and_update_type
        component.update(is_component: false) if Association.where(component_id: component_id).count.zero?
        component.update(is_final_product: false) if Association.where(final_product_id: final_product_id).count.zero?
    end
end
