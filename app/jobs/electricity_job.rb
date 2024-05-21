class ElectricityJob
  def initialize(subdomain, machine_id)
    @current_company_subdomain = subdomain
    Apartment::Tenant.switch!(subdomain)

    @energy_data = Timeseries::OtEnergy.new(subdomain)
    @machine_id = machine_id
    @productions = Production.where(machine_id: @machine_id).where('DATE(created_at) = ?', Time.zone.today)
  end

  def perform
    @productions.each do |production|
      duration = production.duration
      production.update(consumed_electricity: duration)
    end
  end

  def max_attempts
    3
  end

  def queue_name
    'UPDATE_ELECTRICITY'
  end

  def enqueue(job)
    job.priority = 4
  end
end
