class Product < ApplicationRecord
    has_many :components, through: :final_product_associations, source: :component
    has_many :component_associations, foreign_key: 'component_id', class_name: 'Association', dependent: :destroy, inverse_of: 'component'

    has_many :final_products, through: :component_associations, source: :final_product
    has_many :final_product_associations, foreign_key: 'final_product_id', class_name: 'Association', dependent: :destroy, inverse_of: 'final_product'

    def self.filtred_params(params)
        return (current_scope || self) if params.nil?
        result = current_scope || self

        if params[:component].present?
            result = result.where(is_component: true)
        end

        if params[:final].present?
            result = result.where(is_final_product: true)
        end

        if params[:search].present?
            result = result.where('name ilike :search', search: "%#{params[:search].strip}%")
        end

        result
    end
end
