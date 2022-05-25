class DowntimeSerializer < ActiveModel::Serializer
  attributes :downtime_issue_id, :duration, :end_datetime, :note, :planned, :machine_id, :user_id
end
