class DNSDeleteRecordJob
  def initialize(record)
    @record = record
    @zone   = Cloudflair.zone(ENV.fetch('CLOUDFLARE_ZONE_ID', ''))
  end

  def perform
    @zone.dns_records(
      {
        name: "#{@record}.#{@zone.name}"
      }
    )&.first&.delete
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
