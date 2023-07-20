class TeamResourcesMachine < ApplicationRecord
  belongs_to :team_resource
  belongs_to :machine
end
