class Area < ApplicationRecord
  has_many :machines, dependent: :destroy
end
