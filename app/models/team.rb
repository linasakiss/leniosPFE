class Team < ApplicationRecord
  validates :name, presence: true
  belongs_to :shift, optional: true
  belongs_to :area, optional: true

  has_many :team_resources, dependent: :destroy
end
