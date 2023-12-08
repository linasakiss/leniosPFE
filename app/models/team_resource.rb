class TeamResource < ApplicationRecord
  has_many :team_resources_machines, dependent: :destroy
  has_many :machines, through: :team_resources_machines

  belongs_to :function
  belongs_to :team
end
