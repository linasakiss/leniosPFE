class OtProcess
  include Delayed::RecurringJob

  run_every 30.seconds
  
  queue 'OT_PROCESS'

  def perform
    Cron::Ot::ProcessCounter.new.call
  end
end
