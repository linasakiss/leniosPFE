class OrderSerializer < ActiveModel::Serializer
  attributes :number, :uuid, :reference, :duedate, :customer_ref, :customer_name, :step, :note, :custom_properties, :workorders

  has_many :demand_line_items

  def customer_name
    object.customer&.name
  end

  def customer_ref
    object.customer&.reference
  end

  delegate :workorders, to: :object
end
