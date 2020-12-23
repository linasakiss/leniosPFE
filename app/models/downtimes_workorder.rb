class DowntimesWorkorder < ApplicationRecord
  belongs_to :downtime
  belongs_to :workorder
end
