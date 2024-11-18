class WeeklyCompanyStatus
  include Delayed::RecurringJob

  run_every 1.week
  run_at -> { Time.zone.now.next_week(:monday).change(hour: 9) }

  queue 'COMPANY_WEEKLY_STATUS'

  def perform
    Company.all.each do |company|
      Notify::CompanyInfo.new(company).perform_now
    end
  end
end
