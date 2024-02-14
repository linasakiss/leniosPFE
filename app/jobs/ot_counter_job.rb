class OTCounterJob
  def initialize(subdomain, machine_id)
    @subdomain = subdomain
    @machine_id = machine_id
  end

  def perform
    OT::ProcessOtCounter.new(@subdomain, @machine_id).call
  ensure
    Machine.find(@machine_id).update(ot_counter_job_enqued: false)
  end

  def max_attempts
    10
  end

  def queue_name
    'OT_PROCESS'
  end

  def enqueue(job)
    job.priority = 3
  end
end
