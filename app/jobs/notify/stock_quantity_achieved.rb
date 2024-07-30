module Notify
  class StockQuantityAchieved < ApplicationJob
    def initialize(user_id, type, product)
      super
      @user_id = user_id
      @type = type
      @product_id = product
    end

    def perform
      NotifyStockAdminQuantity.max_stock(@user_id, @product_id).deliver_now if @type == 'max'
      NotifyStockAdminQuantity.min_stock(@user_id, @product_id).deliver_now if @type == 'min'
    end

    def max_attempts
      10
    end

    def enqueue(job)
      job.priority = 15
    end
  end
end
