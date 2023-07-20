class AreaDowntimeCategory < ApplicationRecord
  belongs_to :area
  belongs_to :downtime_category
end
