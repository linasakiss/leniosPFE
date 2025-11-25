class QualityCheckAlertJob
  def initialize(transaction_id, user_id, product_id, warehouse_id, company_subdomain)
    @transaction_id = transaction_id
    @user_id = user_id
    @product_id = product_id
    @warehouse_id = warehouse_id
    @company_subdomain = company_subdomain
  end

  def perform
    transaction = Transaction.find_by(id: @transaction_id)
    product = Product.find_by(id: @product_id)
    company = Company.find_by(subdomain: @company_subdomain)
    warehouse = Warehouse.find_by(id: @warehouse_id)

    return if transaction.nil? || product.nil? || company.nil? || warehouse.nil?
    return unless company.email_reception_for_stock_limits == true

    if transaction.next_quality_check_date.present? &&
       Date.current >= (transaction.next_quality_check_date - product.alert_duration.days) &&
       transaction.quantity.to_f.positive?

      Delayed::Job.enqueue(
        Notify::QualityCheckDue.new(@user_id, @product_id, @transaction_id, @warehouse_id),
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
