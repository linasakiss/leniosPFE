class OrderSerializer < ActiveModel::Serializer
  attributes :number, :uuid, :reference, :duedate, :customer_id, :customer_name, :step, :note, :custom_properties, :workorders

  has_many :demand_line_items

  def customer_name
    object.customer&.name
  end

  delegate :workorders, to: :object
end
