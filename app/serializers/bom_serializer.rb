class BomSerializer < ActiveModel::Serializer
  attributes :name, :reference, :required_quantity, :final_product_name, :final_product_ref

  def final_product_ref
    object.product.reference
  end

  def final_product_name
    object.product.name
  end

  def required_quantity
    object.product.all_required_qty_component_references_recursion(object, 1).to_json
  end
end
