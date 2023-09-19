class Operator < ApplicationRecord
  validates :full_name, presence: true

  belongs_to :function, optional: true
  has_many :machines_operators, dependent: :destroy
  has_many :machines, through: :machines_operators, inverse_of: :operators

  accepts_nested_attributes_for :machines, allow_destroy: true

  scope :undeleted_operator, -> { where(deleted: false) }
  scope :deleted_operator, -> { where(deleted: true) }

  def soft_delete
    update(deleted: true)
    update(full_name: "#{full_name} (#{I18n.t('activerecord.attributes.operator.operator_deleted')})")
  end

  def display_name
    "#{number} - #{full_name}"
  end
end
