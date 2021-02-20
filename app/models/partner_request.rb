class PartnerRequest < ApplicationRecord
  enum status: { "pending" => 0, "contacted" => 1, "account_created" => 2, "rejected" => 3 }
  after_create :send_slack_notification

  def send_slack_notification
    if ENV.fetch('SLACK_ENABLED', 'false') == 'true'
      notifier = Slack::Notifier.new ENV.fetch('SLACK_WEBHOOK_URL', '') do
        defaults channel: "#partner-requests",
                 username: "Leanios-concierge"
      end
      notifier.ping "A partner Requests has been seent by #{self.full_name} on behalf of #{self.company} check it out on the dashboard
        :champagne: :champagne: \n> Email: #{self.email} \n> Phone: #{self.telephone}
        \n> ENV : #{Rails.env}"
    end
  end
end
