class DNSRecordJob
  def initialize(record)
    @record = record
    @zone   = ENV.fetch('CLOUDFLARE_ZONE_ID', '')
    @ip     = ENV.fetch('CLOUDFLARE_DESTINATION_IP', '')
  end

  def perform
    Cloudflair.zone(@zone).new_dns_record(
      {
        type: 'A',
        name: @record,
        content: @ip,
        proxied: true
      }
    )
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
