module SmartPlannerProductTools
  # Product currently planned workorders (planned = scheduled on machine)
  def planned_workorders
    workorders.assigned_to_machine
  end

  # workorders where the component is reserved for the production of associated final products
  def reserved_workorders
    Workorder.assigned_to_machine.where(product_id: final_products.pluck(:id))
  end

  # Quantity of this product that is planned to be produced
  def planned_quantity(till = Time.zone.today + 9999.years)
    planned_workorders.where('estimated_finish_datetime <= ?', till).map(&:remaining).sum
  end

  # Demand for Product (wating and planned workorders (internal & external))
  def total_demand_workroders
    workorders.includes(:order).where.not(status: 'completed')
  end

  def external_orders_demand_workorders
    workorders.external.includes(:order).external.where.not(status: 'completed')
  end

  # Total quantity demand (ordered) for product
  def total_demand_quantity(till = Time.zone.today + 9999.years)
    total_demand_workroders.where('orders.duedate <= ?', till).sum(:quantity)
  end

  # Not assigned to machine Pending workorders
  def unplanned_pending_workroders
    workorders.includes(:order).where(status: 'pending', machine_id: nil)
  end

  # Quantity of this product that is reserved for the production of associated final products
  def reserved_quantity
    reserved_workorders.map do |wo|
      wo.product.final_product_associations.find_by(component: self).proportion * wo.remaining
    end.sum
  end

  # Currently avaialable quantity: total in stock - reserved for workorders
  def available_quantity
    quantity - reserved_quantity
  end

  # Check if all needed raw materials are in stock to produce a certain quantity of producto produce target_quantity of Product
  def raw_materials_in_stock?(target_quantity = 1, products_reservation_cache = {})
    # products_reservation_cache: Hash used for reserving/blocking components quantities in caluculations (In cases a product has a component more than once in the tree)

    final_product_associations.each do |fp_association|
      if fp_association.component && fp_association&.component&.final_product_associations
        return false unless fp_association.component.raw_materials_in_stock?(fp_association.component_quantity_needed(target_quantity), products_reservation_cache)
      else
        if fp_association.component && fp_association.component.temporary_available_quantity(products_reservation_cache) >= fp_association.component_quantity_needed(target_quantity)
          temporary_reserve_quantity(products_reservation_cache, fp_association.component.uuid, fp_association.component_quantity_needed(target_quantity))
          next
        end
        return false
      end
    end
    true
  end

  # Fetch cached temporary available quantity
  def temporary_available_quantity(products_reservation_cache)
    available_quantity - products_reservation_cache.dig(uuid).to_i
  end

  # Cache save to reserve quantity
  def temporary_reserve_quantity(products_hash, product_uuid, quantity)
    reserved = products_hash.dig(product_uuid)
    products_hash[product_uuid] = 0 if reserved.nil?
    products_hash[product_uuid] += quantity
  end

  # Check if components inputs (Product last operation only) are available in stock t
  def components_in_stock?(quantity = 1)
    final_product_associations.each do |fp_association|
      next if fp_association.component.quantity >= fp_association.proportion * quantity

      return false
    end
    true
  end

  def below_min_stock?
    return true if quantity < warehouses_products.sum(:min_quantity)

    false
  end

  # def calculate_max_producable_quantities
  #   max_stock_planned = max_producable_quantity_based_on_components_availability_and_schedule
  #   max_stock = max_producable_quantity_based_on_components_availability
  #   self.cached_planned_quantity = planned_quantity
  #   self.cached_total_demand_quantity = total_demand_quantity
  #   if max_stock > 0 || max_stock_planned > 0
  #     self.max_producable_quantity = max_stock
  #     self.max_producable_quantity_planned = max_stock_planned
  #     self
  #   else
  #     return unless default_operation&.operations_machines

  #     min_quantity = default_operation&.operations_machines.map(&:batch_size).min
  #     if raw_materials_in_stock?(min_quantity)
  #       self.max_producable_quantity_stock = min_quantity
  #     else
  #       self.unavailable_to_produce = true
  #     end

  #     self
  #   end
  # end

  # def max_producable_quantity_based_on_components_availability
  #   final_product_associations.includes(:component).map do |a|
  #     blocked_quantity = a.reserved_component_quantity_for_planned_workorders
  #     available_quantity = a.component.quantity - blocked_quantity
  #     return 0 if a.proportion > available_quantity

  #     (available_quantity / a.proportion).to_i
  #   end.min || 0
  # end

  # def max_producable_quantity_based_on_components_availability_and_schedule
  #   final_product_associations.includes(:component).map do |a|
  #     available_quantity = (a.component.quantity + a.component.planned_quantity) - a.component.reserved_quantity
  #     return 0 if a.proportion > available_quantity

  #     (available_quantity / a.proportion).to_i
  #   end.min || 0
  # end
end
