class AssociationSerializer < ActiveModel::Serializer
  attributes :id, :proportion, :unit, :component_id, :component_name, :component_ref, :final_product_id, :final_product_name, :final_product_ref, :wastable, :variable_consumption, :scrapable, :flat, :non_conformity_consumable, :global_waste_consumable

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
end
