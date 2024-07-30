class StockQuantityJob
  def initialize(product_id, user_id, quantity, type)
    @product_id = product_id
    @user_id = user_id
    @quantity = quantity
    @type = type
  end

  def perform
    product = Product.find(@product_id)
    product.update(stock_max_alert_exists: @quantity) if @type == 'max'
    product.update(stock_min_alert_exists: @quantity) if @type == 'min'
    Delayed::Job.enqueue(Notify::StockQuantityAchieved.new(@user_id, @type, @product_id))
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
