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
      electricity = production.consumed_electricity
      production.update(consumed_electricity: electricity)
    end
  end

  def max_attempts
    3
  end

  def queue_name
    'UpdateProductions'
  end

  def enqueue(job)
    job.priority = 4
  end
end
