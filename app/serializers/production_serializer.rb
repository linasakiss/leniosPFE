class ProductionSerializer < ActiveModel::Serializer
  attributes :id, :uuid, :number, :workorder_id, :workorder_ref, :consumed_articles_without_waste, :order_id, :order_ref, :produced_quantity, :user_id, :username, :end_date, :product_id, :product_name, :product_ref, :machine_id, :machine_ref, :quantity, :duration, :total_weight, :unit_weight, :defective_quantity, :performance, :quality, :labor_time, :custom_properties, :reference, :warehouse_name, :warehouse_ref, :operator_number, :setup_time

  has_many :consumed_articles

  def end_date
    object.date
  end

  def product_name
    object.product&.name
  end

  def product_ref
    object.product&.reference
  end

  def machine_ref
    object.machine&.reference
  end

  def consumed_articles_without_waste
    object.consumed_articles_without_waste.to_json
  end

  def produced_quantity
    object.workorder&.produced_quantity
  end

  def workorder_ref
    object.workorder&.reference
  end

  def order_ref
    object&.order&.reference
  end

  def username
    object.user&.full_name
  end

  def warehouse_ref
    warehouse&.reference
  end

  def warehouse_name
    warehouse&.name
  end

  def warehouse
    company = Company.find_by(subdomain: Apartment::Tenant.current)
    return unless company.production_auto_sync_final_products_stock

    Warehouse.undeleted_warehouse.find_by(id: object.product&.default_warehouse_id || company.production_auto_sync_final_products_default_warehouse_id)
  end

  def operator_number
    object.operator_allocations.first.operator.number if object.operator_allocations.any?
  end
end
