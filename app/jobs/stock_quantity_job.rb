class StockQuantityJob
  def initialize(product_id, user_id, quantity, type, current_company_subdomain)
    @product_id = product_id
    @user_id = user_id
    @quantity = quantity
    @type = type
    @current_company_subdomain = current_company_subdomain
  end

  def perform
    product = Product.find(@product_id)
    current_company = Company.find_by(subdomain: @current_company_subdomain)

    product.update(stock_max_alert_exists: @quantity) if @type == 'max'
    product.update(stock_min_alert_exists: @quantity) if @type == 'min'

    return unless current_company.email_reception_for_stock_limits == true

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
