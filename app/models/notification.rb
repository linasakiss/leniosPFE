class Notification < ApplicationRecord
  belongs_to :origin, polymorphic: true, inverse_of: :notifications
end
