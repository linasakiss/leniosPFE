class Subscription < ApplicationRecord
  belongs_to :subscription_type
  belongs_to :company
  enum state: { unpaid: 0, paid: 1, not_set: 2 }

  def remaining_days_until_bi_blockage
    14 - (Time.zone.now.to_date - updated_at.to_date).to_i
  end
end
