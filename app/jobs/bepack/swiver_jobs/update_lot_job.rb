module Bepack
  include Swiver
  class SwiverJobs::UpdateLotJob < ApplicationJob
    queue_as :bepack

    def perform(transaction_id)
      transaction = Transaction.find(transaction_id)
      return unless transaction.transaction_type == 'in'
      Swiver::WebBot.new(transaction.product.name, transaction.quantity, transaction.warehouse.name, transaction.product.total_cost).call
    end
  end
end
