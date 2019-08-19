class Production < ApplicationRecord
  include WithUUID

  belongs_to :product
  belongs_to :user
  belongs_to :company, optional: true
  belongs_to :order, optional: true
  belongs_to :machine, optional: true
  belongs_to :workorder, optional: true

  validates :quantity, presence: true
  validates :quantity, numericality: { greater_than: 0.0 }
  validates :duration, presence: true, numericality: { greater_than: 0.0 }

  after_save :check_date

  def check_date
    update(date: Time.zone.now) if date.nil?
  end

  def date
    super&.strftime('%d %b, %Y')
  end
end
