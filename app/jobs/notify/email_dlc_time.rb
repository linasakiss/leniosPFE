module Notify
  class EmailDlcTime < ApplicationJob
    def initialize(user_id, batch_id)
      super
      @user_id = user_id
      @batch_id = batch_id
    end

    def perform
      NotifyStockAdmin.stock_admin(@user_id, @batch_id).deliver_now
    end

    def max_attempts
      10
    end

    def enqueue(job)
      job.priority = 15
    end
  end
end
