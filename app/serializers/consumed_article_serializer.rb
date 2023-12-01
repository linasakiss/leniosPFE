class ConsumedArticleSerializer < ActiveModel::Serializer
  attributes :id, :item_id, :item_name, :item_ref, :quantity, :unit, :scrap_rate, :reference, :warehouse_ref, :warehouse_name

  def item_id
    object.product_id
  end

  def item_name
    object.product.name
  end

  def item_ref
    object.product.reference
  end

  def warehouse_ref
    warehouse.reference
  end

  delegate :name, to: :warehouse, prefix: true

  def warehouse
    company = Company.find_by(subdomain: Apartment::Tenant.current)
    Warehouse.find(company.production_auto_sync_raw_material_default_warehouse_id)
  end
end
