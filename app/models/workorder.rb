class Workorder < ApplicationRecord
  belongs_to :company
  belongs_to :order
  belongs_to :product
  belongs_to :user, optional: true
  belongs_to :machine, optional: true

  validates :quantity, presence: true

  enum status: %w[pending open production stock archieved]

  def user_name
    user&.firstname
  end

  def produced
    @produced ||= order.productions.where(product: product).sum(:quantity).to_i
  end

  def remaining
    rest = quantity - produced
    return 0 if rest < 0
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
