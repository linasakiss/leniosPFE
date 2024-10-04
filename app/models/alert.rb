class Alert < ApplicationRecord
  belongs_to :alertable, polymorphic: true, inverse_of: :alerts
end
