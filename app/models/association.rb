class Association < ApplicationRecord
  belongs_to :component, class_name: 'Product', inverse_of: 'component_associations'
  belongs_to :final_product, class_name: 'Product', inverse_of: 'final_product_associations'
  belongs_to :operation, optional: true
  belongs_to :bom

  has_many :allocated_products, dependent: :destroy

  has_paper_trail

  validates :component_id, uniqueness: { scope: %i[bom_id operation_id] }

  after_commit :on_create_integrations_callbacks, on: [:create]
  after_commit :on_update_integrations_callbacks, on: [:update]
  after_commit :on_destroy_integrations_callbacks, on: [:destroy]

  validates :proportion, presence: true
  # validates :proportion, numericality: { greater_than: 0 }
  # validates :unit, inclusion: { in: DEFAULT_UNITS }

  after_commit :update_type, on: :create

  before_destroy :check_and_update_type

  def required_component_quantity(workorder)
    if workorder.consumed_article_id.include? component_id
      0
    else
      flat ? proportion.to_f : workorder.remaining.to_f * proportion.to_f
    end
  end

  def previous_order
    bom.associations.order(order: :asc).where('"order" < ?', order).pluck(:component_id).compact
  end

  def first_order?
    bom.associations.order(order: :asc).pluck(:order).first == order
  end

  def unallocated_component_quantity(workorder)
    if flat
      proportion.to_f - workorder.allocated_products.for_product(component.id).sum(:quantity)
    else
      (workorder.remaining.to_f * proportion.to_f) - workorder.allocated_products.for_product(component.id).sum(:quantity)
    end
  end

  def update_type
    component.update(is_component: true)
    final_product.update(is_semi_finished: true, is_component: false) unless final_product.is_final_product
  end

  def on_update_integrations_callbacks
    return unless (Make.active.exists? || Serverless.active.exists?) && !bom.draft?

    Integration.on_update_callbacks(self)
  end

  def on_create_integrations_callbacks
    return unless Make.active.exists? || Serverless.active.exists? && !bom.draft?

    Integration.on_create_callbacks(self)
  end

  def on_destroy_integrations_callbacks
    return unless Make.active.exists? || Serverless.active.exists? && !bom.draft?

    Integration.on_destroy_callbacks(self)
  end

  def check_and_update_type
    component.update(is_component: false) if self.class.where(component_id: component_id).count == 1
    component.update(is_final_product: false) if self.class.where(final_product_id: final_product_id).count == 1
  end

  def unlogic_association?
    final_product.all_final_products_ids_recursion.include?(component.id) || component.id == final_product.id
  end

  def reserved_component_quantity_for_planned_workorders
    Workorder.assigned_to_machine.where(product_id: component.all_final_products_ids_recursion).map(&:remaining).sum * proportion
  end

  def component_quantity_needed(quantity)
    proportion * quantity
  end

  def increment_sequence
    last_sequence = final_product.final_product_associations&.pluck(:sequence)&.max
    self.sequence = (last_sequence.to_i + 5).to_i
  end

  def bom_weight_proportion
    proportion / bom.associations.where(unit: Production::WEIGHT_UNITS).sum(:proportion)
  end
end
