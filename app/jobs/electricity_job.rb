class ElectricityJob
  def initialize(subdomain, machine_id)
    @current_company_subdomain = subdomain
    Apartment::Tenant.switch!(subdomain)

    @energy_data = Timeseries::OtEnergy.new(subdomain)
    @machine_id = machine_id
    @productions = Production.where(machine_id: @machine_id).where('DATE(created_at) = ?', Time.zone.today)
  end

  def perform
    Apartment::Tenant.switch!(subdomain)

    @productions.each do |production|
      production.save_consumed_electricity
      production.workorder&.on_update_integrations_callbacks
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
