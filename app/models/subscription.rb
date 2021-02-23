class Subscription < ApplicationRecord
  belongs_to :subscription_type
  belongs_to :company
  enum state: { unpaid: 0, paid: 1, not_set: 2 }
end
