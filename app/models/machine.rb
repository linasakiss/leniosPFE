class Machine < ApplicationRecord
  belongs_to :company
  has_many :productions
end
