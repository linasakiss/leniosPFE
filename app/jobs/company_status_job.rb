class CompanyStatusJob
  def initialize(subdomain)
    @current_company = Company.find_by(subdomain: subdomain)
  end

  def perform
    Delayed::Job.enqueue(Notify::CompanyInfo.new(@current_company)) if @company.receive_weekly_mails
  end

  def max_attempts
    3
  end

  def queue_name
    'COMPANY_WEEKLY_STATUS'
  end

  def enqueue(job)
    job.priority = 4
  end
end
