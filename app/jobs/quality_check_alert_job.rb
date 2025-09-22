class QualityCheckAlertJob
  def initialize(batch_id, user_id, product_id, warehouse_id, company_subdomain)
    @batch_id = batch_id
    @user_id = user_id
    @product_id = product_id
    @warehouse_id = warehouse_id
    @company_subdomain = company_subdomain
  end

  def perform
    batch = Batch.find_by(id: @batch_id)
    product = Product.find_by(id: @product_id)
    company = Company.find_by(subdomain: @company_subdomain)
    warehouse = Warehouse.find_by(id: @warehouse_id)

    return if batch.nil? || product.nil? || company.nil? || warehouse.nil?
    return unless company.email_reception_for_stock_limits == true

    if batch.next_quality_check_date.present? &&
       Date.current >= (batch.next_quality_check_date - product.alert_duration.days) &&
       batch.quantity.to_f.positive?

      Delayed::Job.enqueue(
        Notify::QualityCheckDue.new(@user_id, @product_id, @batch_id, @warehouse_id),
        run_at: Time.zone.now
      )
    end
  end

  def max_attempts
    3
  end

  def queue_name
    'SCHEDULED_DLC'
  end

  def enqueue(job)
    job.priority = 5
  end
end
