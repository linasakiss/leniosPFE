class Workorder < ApplicationRecord
  belongs_to :company, optional: true
  belongs_to :order, optional: true
  belongs_to :product
  belongs_to :user, optional: true
  belongs_to :machine, optional: true
  has_many   :productions, dependent: :nullify

  validates :quantity, presence: true
  validates :quantity, numericality: { greater_than: 0.0 }

  scope :internal, -> { where(internal: true) }
  scope :external, -> { where(internal: false) }
  scope :pending, -> { where(status: 'pending') }
  scope :in_production, -> { where(status: %w[production stopping]) }

  enum status: { 'pending' => 0, 'production' => 1, 'stopping' => 2, 'paused' => 3, 'completed' => 4 }

  def user_name
    user&.firstname
  end

  def produced
    @produced ||= productions.where(product: product).sum(:quantity).to_i
  end

  def remaining
    rest = quantity - produced
    return 0 if rest.negative?

    rest
  end

  def complete?
    return true if produced >= quantity && machine.nil?

    false
  end

  def open?
    return true if produced < quantity

    false
  end

  def machine_name
    machine&.name
  end

  def quantity_rounded
    quantity.round(0)
  end
end
