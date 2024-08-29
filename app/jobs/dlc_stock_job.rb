class DlcStockJob
  def initialize(product_id, batch_id, user_id)
    @product_id = product_id
    @batch_id = batch_id
    @user_id = user_id
  end

  def perform
    product = Product.find(@product_id)
    product.update(dlc_alert_exists: true)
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
