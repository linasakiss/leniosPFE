class DowntimeIssueConfig < ApplicationRecord
  belongs_to :downtime_issue
  belongs_to :machine

  validates :duration, presence: true
  validates :machine_id, presence: true
end
