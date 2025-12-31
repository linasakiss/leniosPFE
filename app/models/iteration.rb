class Iteration < ApplicationRecord
  belongs_to :workorder
  has_many :allocated_products, dependent: :destroy

  def next_iteration
    workorder.iterations.where('id > ?', id).order(id: :asc).first
  end

  def previous_iteration
    workorder.iterations.where('id < ?', id).order(id: :desc).first
  end

  def last_iteration?
    workorder.iterations.where('id > ?', id).order(id: :asc).any? ? false : true
  end

  def first_iteration?
    workorder.iterations.where('id < ?', id).order(id: :desc).any? ? false : true
  end

  def number
    workorder.iterations.pluck(:id).index(id).to_i + 1
  end

  # check allocation for an iteration
  def check_allocation(component_id)
    association = workorder.product.default_bom.associations.where.not(order: nil).find_by(bom_id: workorder.product.default_bom.id, final_product_id: workorder.product.id, component_id: component_id)

    return true if association.nil? || association.first_order?

    association.previous_order.all? do |comp_id|
      allocated_products.where(product_id: comp_id).any?
    end
  end
end
