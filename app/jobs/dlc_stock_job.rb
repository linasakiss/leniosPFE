class DlcStockJob
  def initialize(warehouse_product_id, product_id, batch_id, user_id)
    @warehouse_product_id = warehouse_product_id
    @product_id = product_id
    @batch_id = batch_id
    @user_id = user_id
  end

  def perform
    warehouse_product = WarehousesProduct.find(@warehouse_product_id)
    warehouse_product.update(dlc_alert_exists: true)
    Delayed::Job.enqueue(Notify::EmailDlcTime.new(@user_id, @batch_id))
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
