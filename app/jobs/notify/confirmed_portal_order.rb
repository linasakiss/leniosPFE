module Notify
  class ConfirmedPortalOrder < ApplicationJob
    def initialize(portal_user_id, portal_order_id)
      super
      @portal_user_id = portal_user_id
      @portal_order_id = portal_order_id
    end

    def perform
      PortalMailer.confirmed_order(@portal_user_id, @portal_order_id).deliver_now
    end

    def max_attempts
      10
    end

    def enqueue(job)
      job.priority = 15
    end
  end
end
