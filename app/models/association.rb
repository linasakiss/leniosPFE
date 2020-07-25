class Association < ApplicationRecord
  belongs_to :component, foreign_key: 'component_id', class_name: 'Product', inverse_of: 'component_associations'
  belongs_to :final_product, foreign_key: 'final_product_id', class_name: 'Product', inverse_of: 'final_product_associations'

  validates :component_id, uniqueness: { scope: :final_product_id }
  validates :proportion, presence: true
  validates :proportion, numericality: { greater_than: 0 }
  validates :unit, inclusion: { in: DEFAULT_UNITS }

  after_commit :update_type, on: :create

  before_destroy :check_and_update_type

  def update_type
    component.update(is_component: true)
  end

  def check_and_update_type
    component.update(is_component: false) if self.class.where(component_id: component_id).count == 1
    component.update(is_final_product: false) if self.class.where(final_product_id: final_product_id).count == 1
  end

  def unlogic_association?
    final_product.all_final_products_ids_recursion.include?(component.id) || component.id == final_product.id
  end
end
