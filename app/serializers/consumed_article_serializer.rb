class ConsumedArticleSerializer < ActiveModel::Serializer
  attributes :id, :product_id, :product_name, :product_ref, :quantity, :unit, :scrap_rate, :reference, :warehouse_ref, :warehouse_name

  def product_name
    object.product.name
  end

  def product_ref
    object.product.reference
  end

  def warehouse_ref
    warehouse&.reference
  end

  def warehouse_name
    warehouse&.name
  end

  def warehouse
    company = Company.find_by(subdomain: Apartment::Tenant.current)
    Warehouse.undeleted_warehouse.find_by(id: company.production_auto_sync_raw_material_default_warehouse_id)
  end
end
