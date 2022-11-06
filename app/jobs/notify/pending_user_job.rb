module Notify
  class PendingUserJob < ApplicationJob
    def initialize(pending_user_id, user_id)
      super
      @pending_user_id = pending_user_id
      @user_id = user_id
    end

    def perform
      NotifyUserMailer.pending_user(@pending_user_id, @user_id).deliver_now
    end

    def max_attempts
      10
    end

    def enqueue(job)
      job.priority = 15
    end
  end
end
