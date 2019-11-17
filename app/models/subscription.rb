class Subscription < ApplicationRecord
  belongs_to :subscription_type
  belongs_to :company
  enum state: [:unpaid, :paid, :not_set]
end
