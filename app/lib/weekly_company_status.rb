class WeeklyCompanyStatus
  include Delayed::RecurringJob

  run_every 1.week
  run_at -> { Time.zone.now.next_week(:monday).change(hour: 9) }

  queue 'COMPANY_WEEKLY_STATUS'

  def perform
    Company.where(receive_weekly_mails: true).find_each do |company|
      Delayed::Job.enqueue(Notify::CompanyInfo.new(company))
    end
  end
end
