module Notify
  class QualityCheckDue < ApplicationJob
    def initialize(user_id, product_id, transaction_id, warehouse_id)
      super
      @user_id = user_id
      @product_id = product_id
      @transaction_id = transaction_id
      @warehouse_id = warehouse_id
    end

    def perform
      user = User.find_by(id: @user_id)
      product = Product.find_by(id: @product_id)
      transaction = Transaction.find_by(id: @transaction_id)
      warehouse = Warehouse.find_by(id: @warehouse_id)

      return if user.blank? || product.blank? || transaction.blank? || warehouse.blank?

      NotifyQualityCheckMailer.alert(user, product, transaction, warehouse).deliver_now
    end

    def max_attempts
      10
    end

    def enqueue(job)
      job.priority = 15
    end
  end
end
