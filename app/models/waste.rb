class Waste < ApplicationRecord
  DEFAULT_UNITS = %w[kg pcs].freeze

  belongs_to :product
  belongs_to :production
  has_one :machine, through: :production

  validates :unit, inclusion: { in: DEFAULT_UNITS }

  
  
  after_initialize :init

  def init
    self.unit  ||= 'kg'
  end
end
