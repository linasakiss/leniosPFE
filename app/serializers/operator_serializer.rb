class OperatorSerializer < ActiveModel::Serializer
  attributes :id, :full_name, :function_id, :number, :machine_ids, :function_ref

  def function_ref
    object.function&.reference
  end
end
