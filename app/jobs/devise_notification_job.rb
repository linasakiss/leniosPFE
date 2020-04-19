class DeviseNotificationJob
  def initialize(devise_mailer, notification, model, *args)
    @notification = notification
    @model = model
    @args = args
    @mailer = devise_mailer
  end

  def perform
    @mailer.send(@notification, @model, *@args).deliver_now
  end

  def max_attempts
    10
  end

  def queue_name
    'DEVISE_NOTIFICATION'
  end

  def enqueue(job)
    job.priority = 15
  end
end
