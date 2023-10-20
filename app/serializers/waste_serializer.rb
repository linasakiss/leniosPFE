class WasteSerializer < ActiveModel::Serializer
  attributes :reference, :quantity, :unit, :waste_type, :created_at, :product_ref, :production_number, :workorder_ref

  has_many :demand_line_items
  delegate :workorders, to: :object

  def product_ref
    object.product.reference
  end

  def production_number
    object.production.number
  end

  def workorder_ref
    object.production.workorder&.reference
  end
end
