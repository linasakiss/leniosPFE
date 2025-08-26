module Notify
  class QualityCheckDue < ApplicationJob
    def initialize(user_id, product_id, batch_id, warehouse_id)
      super
      @user_id = user_id
      @product_id = product_id
      @batch_id = batch_id
      @warehouse_id = warehouse_id
    end

    def perform
      product = Product.find(@product_id)
      batch = Batch.find(@batch_id)
      warehouse = Warehouse.find(@warehouse_id)
      user = User.find(@user_id)

      return if product.nil? || batch.nil? || warehouse.nil? || user.nil?

      NotifyQualityCheckMailer.alert(user, product, batch, warehouse).deliver_now
    end

    def max_attempts
      10
    end

    def enqueue(job)
      job.priority = 15
    end
  end
end
