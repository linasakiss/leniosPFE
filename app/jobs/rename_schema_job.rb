class RenameSchemaJob
  def initialize(subdomain_was, subdomain)
    @subdomain_was = subdomain_was
    @subdomain = subdomain
  end

  def perform
    ActiveRecord::Base.connection.execute("ALTER SCHEMA #{@subdomain_was} RENAME TO #{@subdomain};")
    Delayed::Job.enqueue(Notify::SubdomainChanged.new(@subdomain_was, @subdomain))
  end

  def max_attempts
    10
  end

  def queue_name
    'DNS_MANAGMENT'
  end

  def enqueue(job)
    job.priority = 10
  end
end
