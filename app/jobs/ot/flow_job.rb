module OT
  class FlowJob
    def initialize(subdomain)
      @subdomain = subdomain
    end

    def perform
      OT::ProcessOtFlow.new(@subdomain).call
    end

    def max_attempts
      3
    end

    def queue_name
      'OT_PROCESS'
    end

    def enqueue(job)
      job.priority = 4
    end
  end
end
