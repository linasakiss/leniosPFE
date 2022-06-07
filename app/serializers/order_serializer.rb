class OrderSerializer < ActiveModel::Serializer
  attributes :number, :uuid, :reference, :duedate, :customer_id, :customer_name, :step, :note

  has_many :workorders

  def customer_name
    object.customer.name
  end
end
