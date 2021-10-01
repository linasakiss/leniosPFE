class ConsumedArticleSerializer < ActiveModel::Serializer
  attributes :id, :item_id, :item_name, :item_ref, :quantity, :unit, :scrap_rate

  def item_id
    object.product_id
  end

  def item_name
    object.product.name
  end

  def item_ref
    object.product.reference
  end
end
