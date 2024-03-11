class AssociationSerializer < ActiveModel::Serializer
  attributes :proportion, :unit, :component_name, :component_ref, :reference, :final_product_name, :final_product_ref, :wastable, :variable_consumption, :scrapable, :flat, :non_conformity_consumable, :global_waste_consumable, :required_quantity

  def component_name
    object.component.name
  end

  def component_ref
    object.component.reference
  end

  def final_product_name
    object.final_product.name
  end

  def final_product_ref
    object.final_product.reference
  end

  def required_quantity
    object.bom.product.all_required_qty_component_references_recursion(object.bom, 1).to_json
  end
end
