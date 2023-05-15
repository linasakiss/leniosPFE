class Area < ApplicationRecord
  has_many :machines, dependent: :nullify
end
