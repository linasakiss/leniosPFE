class Workorder < ApplicationRecord
  belongs_to :company, optional: true
  belongs_to :order, optional: true
  belongs_to :product
  belongs_to :user, optional: true
  belongs_to :machine, optional: true
  has_many   :productions, dependent: :nullify
  has_many   :order_productions, through: :order, source: :productions

  validates :quantity, presence: true
  validates :quantity, numericality: { greater_than: 0.0 }

  scope :internal, -> { where(internal: true) }
  scope :external, -> { where(internal: false) }

  def user_name
    user&.firstname
  end

  def produced
    @produced ||=
      if order_productions.where(product: product).any?
        order_productions.where(product: product).sum(:quantity).to_i
      else
        productions.where(product: product).sum(:quantity).to_i
      end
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
end
