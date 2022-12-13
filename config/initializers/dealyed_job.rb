Delayed::Worker.sleep_delay = ENV.fetch('DELAYED_JOB_SLEEP_DELAY', 2).to_i
Delayed::Worker.default_priority = 10
Delayed::Worker.destroy_failed_jobs = false
Delayed::Worker.default_queue_name = ENV.fetch('DELAYED_JOB_DEFAULT_QUEUE', 'default')

Delayed::Backend::ActiveRecord.configure do |config|
  config.reserve_sql_strategy = :default_sql
end

class MultiTenantPlugin < ::Delayed::Plugin
  callbacks do |lifecycle|
    lifecycle.before(:enqueue) do |job|
      job.tenant = Apartment::Tenant.current
    end

    lifecycle.around(:perform) do |worker, job, &block|
      Apartment::Tenant.switch(job.tenant) do
        block.call(worker, job)
      end
    end
  end
end

Delayed::Worker.plugins << MultiTenantPlugin

class DelayedJobExceptionNotification < Delayed::Plugin
  callbacks do |lifecycle|
    lifecycle.around(:invoke_job) do |job, *args, &block|
      block.call(job, *args)
    rescue StandardError => e
      ExceptionNotifier.notify_exception(e, data: { job: job, job_id: job.id, job_args: args, tenant: job.tenant, env: ENV.fetch('RAILS_ENV', '') })
      raise e
    end
  end
end

Delayed::Worker.plugins << DelayedJobExceptionNotification
