module Notify
  class SubdomainChanged < ApplicationJob
    def initialize(subdomain_was, subdomain)
      super
      @subdomain_was = subdomain_was
      @subdomain = subdomain
    end

    def perform
      PortalMailer.domain_changed(@subdomain_was, @subdomain).deliver_now
    end

    def max_attempts
      10
    end

    def enqueue(job)
      job.priority = 15
    end
  end
end
