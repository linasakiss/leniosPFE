class ImageStockUpdateJob
  def initialize(subdomain, batch_params, current_app)
    @current_company_subdomain = subdomain
    @batch_params = batch_params
    @current_app = current_app
  end

  def perform
    Apartment::Tenant.switch!(@current_company_subdomain)

    Transaction.inbound.destroy_all
    WarehousesProduct.destroy_all
    @batch_params['_json'].each do |batch_param|
      warehouse = Warehouse.undeleted_warehouse.find_or_create_by(reference: batch_param[:warehouse_ref])
      if batch_param[:warehouse_name].empty?
        warehouse.name = batch_param[:warehouse_ref].gsub(/-nil|-None|-$/, '') if batch_param[:warehouse_ref].present?
      elsif batch_param[:warehouse_name].present?
        warehouse.name = batch_param[:warehouse_name]
      end
      warehouse.save if warehouse.changed?

      batch_number = batch_param[:batch_number]
      product_details = batch_param[:product]
      return render_error('Product details not found') if product_details.nil?

      product_ref = product_details[:reference]
      return render_error('Product Reference not found') if product_ref.nil?

      quantity = batch_param[:quantity]
      next if quantity.nil? || quantity.zero?

      return render_error('Quantity not found') if quantity.nil?

      product = Product.find_or_initialize_by(reference: product_ref)
      product.assign_attributes(product_details.compact)
      product.save if product.changed?

      return render_error('Product not found') if product.nil?

      if batch_number.nil?
        Transaction.create!(
          product: product,
          warehouse: warehouse,
          transaction_type: 'in',
          quantity: quantity,
          transactorable: @current_app,
          date: Time.zone.now
        )
      else
        batch = Batch.find_or_initialize_by(number: batch_number)
        batch.assign_attributes(
          quantity: quantity,
          product: product,
          image_stock_source: true,
          image_stock_time: Time.zone.now,
          number: batch_number
        )
        if batch.save!
          Transaction.create!(
            product: product,
            warehouse: warehouse,
            transaction_type: 'in',
            quantity: quantity,
            transactorable: @current_app,
            batch_id: batch.id,
            date: Time.zone.now
          )
        end
      end
    end
  end

  def max_attempts
    3
  end

  def queue_name
    'SCHEDULED_DLC'
  end

  def enqueue(job)
    job.priority = 4
  end
end
